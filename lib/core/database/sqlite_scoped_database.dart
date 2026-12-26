part of 'sqlite_datasource_base.dart';

/// SQL capabilities valid only for the lifetime of a protected operation.
sealed class SqliteScopedExecutor {
  SqliteScopedExecutor._(this._executor, [this._onError]);

  final DatabaseExecutor _executor;
  final void Function(Object, StackTrace)? _onError;
  final Object _authorizationZoneKey = Object();
  bool _open = true;
  int _pending = 0;
  Completer<void>? _drained;

  void _checkOpen() {
    if (!_open) {
      throw StateError('SQLite operation scope has ended');
    }
    if (!identical(Zone.current[_authorizationZoneKey], this)) {
      throw StateError('SQLite operation scope is not authorized');
    }
  }

  Future<T> _run<T>(Future<T> Function() action) {
    if (_onError == null) return _runNormally(action);
    try {
      _checkOpen();
    } catch (error, stack) {
      return Future.error(error, stack);
    }
    _pending++;
    final result = Future<T>.sync(action);
    result.then<void>(
      (_) => _complete(),
      onError: (Object error, StackTrace stack) {
        _onError(error, stack);
        _complete();
      },
    );
    return result;
  }

  Future<T> _runNormally<T>(Future<T> Function() action) async {
    _checkOpen();
    _pending++;
    try {
      return await action();
    } finally {
      _complete();
    }
  }

  void _complete() {
    _pending--;
    if (_pending == 0) {
      _drained?.complete();
    }
  }

  Future<void> _finish() async {
    _open = false;
    if (_pending != 0) {
      _drained = Completer<void>();
      await _drained!.future;
    }
  }

  Future<List<Map<String, Object?>>> query(
    String table, {
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) => _run(
    () => _executor.query(
      table,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    ),
  );

  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    ConflictAlgorithm? conflictAlgorithm,
  }) => _run(
    () => _executor.insert(table, values, conflictAlgorithm: conflictAlgorithm),
  );

  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  }) => _run(
    () => _executor.update(table, values, where: where, whereArgs: whereArgs),
  );

  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) =>
      _run(() => _executor.delete(table, where: where, whereArgs: whereArgs));

  SqliteScopedBatch batch() {
    _checkOpen();
    return SqliteScopedBatch._(this, _executor.batch());
  }
}

final class SqliteScopedDatabase extends SqliteScopedExecutor {
  SqliteScopedDatabase._(
    this._database, [
    void Function(Object, StackTrace)? onError,
  ]) : super._(_database, onError);

  final Database _database;

  Future<T> transaction<T>(
    Future<T> Function(SqliteScopedTransaction transaction) operation, {
    bool? exclusive,
  }) => _run(
    () => _database.transaction((transaction) async {
      Object? failure;
      StackTrace? failureStack;
      void recordFailure(Object error, StackTrace stack) {
        failure ??= error;
        failureStack ??= stack;
        _onError!(error, stack);
      }

      final scope = SqliteScopedTransaction._(
        transaction,
        _onError == null ? null : recordFailure,
      );
      try {
        final result = await runZoned(
          () => operation(scope),
          zoneValues: {scope._authorizationZoneKey: scope},
        );
        await scope._finish();
        if (failure case final error?) {
          Error.throwWithStackTrace(error, failureStack!);
        }
        return result;
      } finally {
        await scope._finish();
      }
    }, exclusive: exclusive),
  );
}

final class SqliteSchemaExecutor extends SqliteScopedExecutor {
  SqliteSchemaExecutor._(super._executor, super._onError) : super._();

  Future<void> execute(String sql, [List<Object?>? arguments]) =>
      _run(() => _executor.execute(sql, arguments));
}

final class SqliteScopedTransaction extends SqliteScopedExecutor {
  SqliteScopedTransaction._(Transaction super._executor, super._onError)
    : super._();
}

final class SqliteScopedBatch {
  SqliteScopedBatch._(this._scope, this._batch);

  final SqliteScopedExecutor _scope;
  final Batch _batch;

  void insert(String table, Map<String, Object?> values) {
    _scope._checkOpen();
    _batch.insert(table, values);
  }

  Future<List<Object?>> commit() => _scope._run(() => _batch.commit());
}
