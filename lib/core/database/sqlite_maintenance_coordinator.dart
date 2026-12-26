part of 'sqlite_datasource_base.dart';

enum SqliteMaintenanceState { idle, enteringMaintenance, maintenance, failed }

/// Coordinates maintenance of the connections owned by this isolate.
final class SqliteMaintenanceCoordinator {
  SqliteMaintenanceCoordinator._();

  static final SqliteMaintenanceCoordinator shared =
      SqliteMaintenanceCoordinator._();

  final SqliteOperationGate _gate = SqliteOperationGate.shared;
  SqliteMaintenanceState _state = SqliteMaintenanceState.idle;
  Future<SqliteMaintenanceLease>? _pendingLease;
  SqliteMaintenanceLease? _lease;
  bool _running = false;
  bool _exiting = false;
  Completer<void>? _runFinished;
  final Object _sessionZoneKey = Object();
  Object? _failure;
  StackTrace? _failureStackTrace;

  SqliteMaintenanceState get state => _state;
  Object? get failure => _failure;
  StackTrace? get failureStackTrace => _failureStackTrace;

  /// A timeout reports failure but leaves the gate blocked while it drains.
  Future<void> enter({Duration? timeout}) async {
    if (_state != SqliteMaintenanceState.idle) {
      throw StateError('SQLite maintenance is already in progress');
    }
    _gate.assertOutsideOperation();
    if (_gate.state != SqliteGateState.idle) {
      throw StateError('SQLite operation gate is already reserved');
    }
    _state = SqliteMaintenanceState.enteringMaintenance;
    final pending = _gate.enterMaintenance();
    _pendingLease = pending;
    try {
      _lease = timeout == null ? await pending : await pending.timeout(timeout);
      _pendingLease = null;
      _state = SqliteMaintenanceState.maintenance;
    } catch (error, stack) {
      _fail(error, stack);
      rethrow;
    }
  }

  /// Recovers a timed-out entry only after the original drain finishes.
  Future<void> recover() async {
    if (_state != SqliteMaintenanceState.failed ||
        _running ||
        _pendingLease == null) {
      throw StateError('SQLite maintenance is not ready for recovery');
    }
    _gate.assertOutsideOperation();
    _state = SqliteMaintenanceState.enteringMaintenance;
    try {
      _lease = await _pendingLease!;
      _pendingLease = null;
    } catch (error, stack) {
      _fail(error, stack);
      rethrow;
    }
    _failure = null;
    _failureStackTrace = null;
    _state = SqliteMaintenanceState.maintenance;
  }

  /// Runs authorized SQL while ordinary datasource operations remain blocked.
  /// The callback must await all work that may use the maintenance session.
  Future<T> run<T>(
    Future<T> Function(SqliteMaintenanceSession session) operation,
  ) async {
    if (_state != SqliteMaintenanceState.maintenance || _running || _exiting) {
      throw StateError('SQLite maintenance is not available');
    }
    return _runSession(operation, repairing: false);
  }

  /// Repairs or explicitly acknowledges a failure while the gate is held.
  Future<T> repair<T>(
    Future<T> Function(SqliteMaintenanceSession session) operation,
  ) async {
    if (_state != SqliteMaintenanceState.failed ||
        _running ||
        _exiting ||
        _lease == null ||
        _pendingLease != null) {
      throw StateError('SQLite maintenance is not ready for repair');
    }
    return _runSession(operation, repairing: true);
  }

  Future<T> _runSession<T>(
    Future<T> Function(SqliteMaintenanceSession session) operation, {
    required bool repairing,
  }) async {
    _running = true;
    final finished = Completer<void>();
    _runFinished = finished;
    final session = SqliteMaintenanceSession._(this, repairing);
    try {
      final result = await _lease!.runExclusive(() async {
        try {
          final result = await runZoned(
            () => operation(session),
            zoneValues: {
              session._authorizationZoneKey: session,
              _sessionZoneKey: true,
            },
          );
          await session._finish();
          if (session._failure case final failure?) {
            Error.throwWithStackTrace(failure, session._failureStackTrace!);
          }
          return result;
        } catch (error, stack) {
          await session._finish();
          _fail(error, stack);
          rethrow;
        }
      });
      if (repairing) {
        _failure = null;
        _failureStackTrace = null;
        _state = SqliteMaintenanceState.maintenance;
      }
      return result;
    } catch (error, stack) {
      _fail(error, stack);
      rethrow;
    } finally {
      _running = false;
      _runFinished = null;
      finished.complete();
    }
  }

  /// Releases the gate only after maintenance has completed successfully.
  Future<void> exit() async {
    if (_state != SqliteMaintenanceState.maintenance || _exiting) {
      throw StateError('SQLite maintenance cannot be released');
    }
    if (_running && Zone.current[_sessionZoneKey] == true) {
      throw StateError('Cannot exit SQLite maintenance from its operation');
    }
    _exiting = true;
    try {
      final finished = _runFinished;
      if (finished != null) await finished.future;
      if (_state != SqliteMaintenanceState.maintenance) {
        throw StateError('SQLite maintenance cannot be released');
      }
      await _lease!.release();
      _lease = null;
      _state = SqliteMaintenanceState.idle;
    } catch (error, stack) {
      if (_state != SqliteMaintenanceState.failed) _fail(error, stack);
      rethrow;
    } finally {
      _exiting = false;
    }
  }

  void _fail(Object error, StackTrace stack) {
    _failure = error;
    _failureStackTrace = stack;
    _state = SqliteMaintenanceState.failed;
  }
}

/// Temporary maintenance-only access to already-open datasource connections.
final class SqliteMaintenanceSession {
  SqliteMaintenanceSession._(this._coordinator, this._repairing);

  final SqliteMaintenanceCoordinator _coordinator;
  final bool _repairing;
  final Object _authorizationZoneKey = Object();
  final Object _scopeZoneKey = Object();
  bool _open = true;
  int _pending = 0;
  Completer<void>? _drained;
  Object? _failure;
  StackTrace? _failureStackTrace;

  Future<T> withDatabase<T>(
    SqliteDatasourceBase source,
    Future<T> Function(SqliteScopedDatabase database) operation,
  ) {
    if (!_open ||
        _coordinator.state !=
            (_repairing
                ? SqliteMaintenanceState.failed
                : SqliteMaintenanceState.maintenance) ||
        _failure != null) {
      throw StateError('SQLite maintenance session is not active');
    }
    if (!identical(Zone.current[_authorizationZoneKey], this)) {
      final error = StateError('SQLite maintenance session is not authorized');
      _recordFailure(error, StackTrace.current);
      throw error;
    }
    if (Zone.current[_scopeZoneKey] == true) {
      final error = StateError(
        'Nested maintenance database scopes are not allowed',
      );
      _recordFailure(error, StackTrace.current);
      throw error;
    }
    final database = source._openedDatabase;
    if (database == null || !database.isOpen) {
      final error = StateError(
        '${source.databaseName} is not open for maintenance',
      );
      _recordFailure(error, StackTrace.current);
      throw error;
    }
    _pending++;
    final result = _withScope(database, operation);
    result.then<void>(
      (_) => _complete(),
      onError: (Object error, StackTrace stack) {
        _recordFailure(error, stack);
        _complete();
      },
    );
    return result;
  }

  Future<T> _withScope<T>(
    Database database,
    Future<T> Function(SqliteScopedDatabase database) operation,
  ) async {
    final scope = SqliteScopedDatabase._(database, _recordFailure);
    try {
      return await runZoned(
        () => operation(scope),
        zoneValues: {_scopeZoneKey: true, scope._authorizationZoneKey: scope},
      );
    } finally {
      await scope._finish();
    }
  }

  void _recordFailure(Object error, StackTrace stack) {
    _failure ??= error;
    _failureStackTrace ??= stack;
  }

  void _complete() {
    _pending--;
    if (_pending == 0) _drained?.complete();
  }

  Future<void> _finish() async {
    _open = false;
    if (_pending != 0) {
      _drained ??= Completer<void>();
      await _drained!.future;
    }
  }
}
