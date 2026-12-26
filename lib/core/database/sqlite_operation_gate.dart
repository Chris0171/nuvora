import 'dart:async';

import 'package:flutter/foundation.dart';

enum SqliteGateState { idle, enteringMaintenance, maintenance }

/// Coordinates operations within one Dart isolate.
class SqliteOperationGate {
  SqliteOperationGate._();

  @visibleForTesting
  factory SqliteOperationGate.forTesting() => SqliteOperationGate._();

  static final SqliteOperationGate shared = SqliteOperationGate._();

  final Object _zoneKey = Object();
  final Object _maintenanceZoneKey = Object();
  SqliteGateState _state = SqliteGateState.idle;
  Completer<void>? _resume;
  Completer<void>? _drained;
  int _active = 0;
  Object? _owner;

  SqliteGateState get state => _state;
  int get activeOperations => _active;

  void assertOutsideOperation() {
    if (_activeContext() != null) {
      throw StateError('Cannot enter maintenance inside an active operation');
    }
  }

  _OperationLease? _activeContext() {
    var context = Zone.current[_zoneKey] as _OperationLease?;
    while (context != null && !context.active) {
      context = context.parent;
    }
    return context;
  }

  /// The callback must await all work that may use its SQLite lease.
  ///
  /// Do not launch SQLite work that outlives the callback. Nested gate
  /// operations already started are drained, but arbitrary futures are not.
  Future<T> run<T>(Future<T> Function() operation) async {
    final maintenance = Zone.current[_maintenanceZoneKey];
    if (maintenance is SqliteMaintenanceLease && maintenance._executing) {
      throw StateError('Normal SQLite operations cannot run in maintenance');
    }
    final parent = _activeContext();
    if (parent == null) {
      while (_resume != null) {
        await _resume!.future;
      }
    }

    final lease = _OperationLease(parent);
    parent?._startChild();
    _active++;
    try {
      return await runZoned(operation, zoneValues: {_zoneKey: lease});
    } finally {
      lease.active = false;
      await lease._drainChildren();
      _active--;
      parent?._finishChild();
      if (_active == 0) {
        final drained = _drained;
        if (drained != null && !drained.isCompleted) drained.complete();
      }
    }
  }

  Future<SqliteMaintenanceLease> enterMaintenance() async {
    assertOutsideOperation();
    if (_state != SqliteGateState.idle) {
      throw StateError('SQLite maintenance is already in progress');
    }

    final owner = Object();
    _owner = owner;
    _resume = Completer<void>();
    _state = SqliteGateState.enteringMaintenance;
    if (_active != 0) {
      _drained = Completer<void>();
      await _drained!.future;
    }
    _drained = null;
    _state = SqliteGateState.maintenance;
    return SqliteMaintenanceLease._(this, owner);
  }

  void _release(Object owner) {
    if (!identical(_owner, owner)) {
      throw StateError('SQLite maintenance lease is not active');
    }
    final resume = _resume!;
    _owner = null;
    _resume = null;
    _state = SqliteGateState.idle;
    resume.complete();
  }
}

class SqliteMaintenanceLease {
  SqliteMaintenanceLease._(this._gate, this._owner);

  final SqliteOperationGate _gate;
  final Object _owner;
  bool _executing = false;
  bool _releasing = false;
  Completer<void>? _executionFinished;

  /// Runs maintenance code without granting it a normal operation lease.
  /// The callback must await all work that may use its maintenance session.
  Future<T> runExclusive<T>(Future<T> Function() operation) async {
    if (!identical(_gate._owner, _owner) ||
        _gate._state != SqliteGateState.maintenance ||
        _releasing) {
      throw StateError('SQLite maintenance lease is not active');
    }
    if (_executing) {
      throw StateError('SQLite maintenance operation already running');
    }
    _executing = true;
    final finished = Completer<void>();
    _executionFinished = finished;
    try {
      return await runZoned(
        operation,
        zoneValues: {_gate._maintenanceZoneKey: this},
      );
    } finally {
      _executing = false;
      _executionFinished = null;
      finished.complete();
    }
  }

  Future<void> release() async {
    if (!identical(_gate._owner, _owner) || _releasing) {
      throw StateError('SQLite maintenance lease is not active');
    }
    if (identical(Zone.current[_gate._maintenanceZoneKey], this) &&
        _executing) {
      throw StateError('Cannot release SQLite maintenance from its operation');
    }
    _releasing = true;
    try {
      final finished = _executionFinished;
      if (finished != null) await finished.future;
      _gate._release(_owner);
    } catch (_) {
      _releasing = false;
      rethrow;
    }
  }
}

class _OperationLease {
  _OperationLease(this.parent);

  final _OperationLease? parent;
  bool active = true;
  int _children = 0;
  Completer<void>? _drained;

  void _startChild() => _children++;

  void _finishChild() {
    _children--;
    if (_children == 0) _drained?.complete();
  }

  Future<void> _drainChildren() async {
    if (_children != 0) {
      _drained = Completer<void>();
      await _drained!.future;
    }
  }
}
