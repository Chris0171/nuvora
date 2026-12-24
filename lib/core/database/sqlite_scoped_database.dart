part of 'sqlite_datasource_base.dart';

/// SQL capabilities valid only for the lifetime of a protected operation.
sealed class SqliteScopedExecutor {
  SqliteScopedExecutor._(
    this._executor, [
    this._onError,
    this._allowRawQuery = true,
  ]);

  final DatabaseExecutor _executor;
  final void Function(Object, StackTrace)? _onError;
  final bool _allowRawQuery;
  bool _open = true;
  int _pending = 0;
  Completer<void>? _drained;

  void _checkOpen() {
    if (!_open) {
      throw StateError('SQLite operation scope has ended');
    }
  }

  Future<T> _run<T>(Future<T> Function() action) {
    if (_onError == null) return _runNormally(action);
    if (!_open) {
      return Future.error(StateError('SQLite operation scope has ended'));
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

  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) => _run(() {
    if (!_allowRawQuery) {
      throw StateError('Raw SQL is not allowed during SQLite maintenance');
    }
    return _executor.rawQuery(sql, arguments);
  });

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
    bool allowRawQuery = true,
  ]) : super._(_database, onError, allowRawQuery);

  final Database _database;

  Future<T> transaction<T>(
    Future<T> Function(SqliteScopedTransaction transaction) operation,
  ) => _run(
    () => _database.transaction((transaction) async {
      final scope = SqliteScopedTransaction._(
        transaction,
        _onError,
        _allowRawQuery,
      );
      try {
        return await operation(scope);
      } finally {
        await scope._finish();
      }
    }),
  );
}

final class SqliteScopedTransaction extends SqliteScopedExecutor {
  SqliteScopedTransaction._(
    Transaction super._executor,
    super._onError,
    super._allowRawQuery,
  ) : super._();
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
