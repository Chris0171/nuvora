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
    _active++;
    try {
      return await runZoned(operation, zoneValues: {_zoneKey: lease});
    } finally {
      lease.active = false;
      _active--;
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

  /// Runs maintenance code without granting it a normal operation lease.
  Future<T> runExclusive<T>(Future<T> Function() operation) async {
    if (!identical(_gate._owner, _owner) ||
        _gate._state != SqliteGateState.maintenance) {
      throw StateError('SQLite maintenance lease is not active');
    }
    if (_executing) {
      throw StateError('SQLite maintenance operation already running');
    }
    _executing = true;
    try {
      return await runZoned(
        operation,
        zoneValues: {_gate._maintenanceZoneKey: this},
      );
    } finally {
      _executing = false;
    }
  }

  void release() {
    if (_executing) {
      throw StateError('SQLite maintenance operation is still running');
    }
    _gate._release(_owner);
  }
}

class _OperationLease {
  _OperationLease(this.parent);

  final _OperationLease? parent;
  bool active = true;
}
