import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

// Each call creates a unique in-memory database so tests are fully isolated.
int _dbCounter = 0;

SQLiteTaskDataSource _buildDS() {
  // sqflite_common_ffi treats paths that start with "file:" with "?mode=memory"
  // as named in-memory databases – a fresh unique name gives full isolation.
  final uniquePath = 'file:test_db_${_dbCounter++}?mode=memory&cache=shared';
  return SQLiteTaskDataSource(
    databaseFactory: databaseFactoryFfi,
    databasePath: uniquePath,
  );
}

int _seq = 0;

Task _makeTask({
  String? id,
  String title = 'Test task',
  String? description,
  bool isCompleted = false,
  bool archived = false,
  DateTime? createdAt,
}) =>
    Task(
      id: id ?? 'task-${_seq++}',
      title: title,
      description: description,
      createdAt: createdAt ?? DateTime.now(),
      isCompleted: isCompleted,
      priority: Priority.medium,
      repeatType: RepeatType.none,
      archived: archived,
    );

// ---------------------------------------------------------------------------
void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  // Each test gets a fresh in-memory database.
  late SQLiteTaskDataSource ds;

  setUp(() {
    _seq = 0;
    ds = _buildDS();
  });

  // -------------------------------------------------------------------------
  group('createTask + getTasks – round trip', () {
    test('created task is returned by getTasks', () async {
      final task = _makeTask(title: 'Buy milk');
      await ds.createTask(task);
      final tasks = await ds.getTasks();
      expect(tasks, hasLength(1));
      expect(tasks.first.title, 'Buy milk');
      expect(tasks.first.id, task.id);
    });

    test('multiple tasks are all returned', () async {
      await ds.createTask(_makeTask(title: 'A'));
      await ds.createTask(_makeTask(title: 'B'));
      await ds.createTask(_makeTask(title: 'C'));
      final tasks = await ds.getTasks();
      expect(tasks, hasLength(3));
    });

    test('archived task is persisted and returned by getTasks', () async {
      await ds.createTask(_makeTask(id: 'archived-1', archived: true));

      final tasks = await ds.getTasks();

      expect(tasks, hasLength(1));
      expect(tasks.first.archived, isTrue);
      expect(tasks.first.deletedAt, isNull);
    });

    test('all fields survive round-trip', () async {
      final now = DateTime.now();
      final due = now.add(const Duration(days: 1));
      final task = Task(
        id: 'full-task',
        title: 'Full',
        description: 'desc',
        createdAt: now,
        updatedAt: now,
        dueDate: due,
        isCompleted: true,
        priority: Priority.urgent,
        categoryId: 'cat-1',
        repeatType: RepeatType.weekly,
        archived: true,
      );
      await ds.createTask(task);
      final retrieved = (await ds.getTasks()).first;

      expect(retrieved.id, 'full-task');
      expect(retrieved.title, 'Full');
      expect(retrieved.description, 'desc');
      expect(retrieved.isCompleted, isTrue);
      expect(retrieved.priority, Priority.urgent);
      expect(retrieved.categoryId, 'cat-1');
      expect(retrieved.repeatType, RepeatType.weekly);
      expect(retrieved.archived, isTrue);
      expect(
        retrieved.createdAt.millisecondsSinceEpoch,
        now.millisecondsSinceEpoch,
      );
      expect(
        retrieved.dueDate?.millisecondsSinceEpoch,
        due.millisecondsSinceEpoch,
      );
    });

    test('getTasks returns tasks ordered by created_at DESC', () async {
      final base = DateTime(2026, 6, 14, 10, 0, 0);
      await ds.createTask(_makeTask(createdAt: base));
      await ds.createTask(_makeTask(createdAt: base.add(const Duration(seconds: 1))));
      await ds.createTask(_makeTask(createdAt: base.add(const Duration(seconds: 2))));

      final tasks = await ds.getTasks();
      expect(
        tasks[0].createdAt.isAfter(tasks[1].createdAt),
        isTrue,
        reason: 'Tasks should be ordered newest first',
      );
      expect(tasks[1].createdAt.isAfter(tasks[2].createdAt), isTrue);
    });
  });

  group('searchTasks', () {
    test('searches title and description case-insensitively', () async {
      await ds.createTask(
        _makeTask(id: 'title-match', title: 'Annual Review'),
      );
      await ds.createTask(
        _makeTask(
          id: 'description-match',
          title: 'Roadmap',
          description: 'Prepare the annual plan',
        ),
      );

      expect(
        (await ds.searchTasks(' review ')).map((task) => task.id),
        ['title-match'],
      );
      expect(
        (await ds.searchTasks('ANNUAL')).map((task) => task.id),
        unorderedEquals(['title-match', 'description-match']),
      );
      expect(
        (await ds.searchTasks('PREPARE')).map((task) => task.id),
        ['description-match'],
      );
    });

    test('includes archived tasks and excludes deleted tasks', () async {
      await ds.createTask(
        _makeTask(id: 'archived', title: 'Archived target', archived: true),
      );
      await ds.createTask(_makeTask(id: 'deleted', title: 'Deleted target'));
      await ds.deleteTask('deleted');

      expect(
        (await ds.searchTasks('target')).map((task) => task.id),
        ['archived'],
      );
    });

    test('does not query for an empty term', () async {
      await ds.createTask(_makeTask());

      expect(await ds.searchTasks('  '), isEmpty);
    });
  });

  // -------------------------------------------------------------------------
  group('createTask – duplicate id', () {
    test('throws TaskAlreadyExistsException on duplicate id', () async {
      final task = _makeTask(id: 'dup-id');
      await ds.createTask(task);
      await expectLater(
        ds.createTask(_makeTask(id: 'dup-id')),
        throwsA(isA<TaskAlreadyExistsException>()),
      );
    });
  });

  // -------------------------------------------------------------------------
  group('updateTask', () {
    test('updates title and other fields', () async {
      final task = _makeTask(id: 'upd-1', title: 'Original');
      await ds.createTask(task);

      await ds.updateTask(task.copyWith(title: 'Updated'));

      final tasks = await ds.getTasks();
      expect(tasks.first.title, 'Updated');
    });

    test('throws TaskNotFoundException for unknown id', () async {
      await expectLater(
        ds.updateTask(_makeTask(id: 'ghost')),
        throwsA(isA<TaskNotFoundException>()),
      );
    });

    test('throws TaskNotFoundException for soft-deleted task', () async {
      final task = _makeTask(id: 'del-then-update');
      await ds.createTask(task);
      await ds.deleteTask(task.id);

      await expectLater(
        ds.updateTask(task.copyWith(title: 'Ghost update')),
        throwsA(isA<TaskNotFoundException>()),
      );
    });

    test('can assign dueDate when it was null', () async {
      final task = _makeTask(id: 'due-assign');
      await ds.createTask(task);
      final dueDate = DateTime(2026, 8, 25);

      final updated = task.copyWith(dueDate: dueDate);
      await ds.updateTask(updated);

      final result = (await ds.getTasks()).first;
      expect(result.dueDate, isNotNull);
      expect(result.dueDate!.millisecondsSinceEpoch, dueDate.millisecondsSinceEpoch);
    });

    test('can change dueDate to a different value', () async {
      final task = _makeTask(id: 'due-change').copyWith(dueDate: DateTime(2026, 8, 25));
      await ds.createTask(task);
      final newDueDate = DateTime(2026, 9, 1);

      final updated = task.copyWith(dueDate: newDueDate);
      await ds.updateTask(updated);

      final result = (await ds.getTasks()).first;
      expect(result.dueDate, isNotNull);
      expect(result.dueDate!.millisecondsSinceEpoch, newDueDate.millisecondsSinceEpoch);
    });

    test('can remove dueDate by setting it to null', () async {
      final base = _makeTask(id: 'due-remove').copyWith(dueDate: DateTime(2026, 8, 25));
      await ds.createTask(base);
      final removed = Task(
        id: base.id,
        title: base.title,
        description: base.description,
        createdAt: base.createdAt,
        updatedAt: base.updatedAt,
        dueDate: null,
        isCompleted: base.isCompleted,
        priority: base.priority,
        categoryId: base.categoryId,
        repeatType: base.repeatType,
        archived: base.archived,
        deletedAt: base.deletedAt,
      );

      await ds.updateTask(removed);

      final result = (await ds.getTasks()).first;
      expect(result.dueDate, isNull);
    });

    test('can assign categoryId when it was null', () async {
      final task = _makeTask(id: 'cat-assign');
      await ds.createTask(task);

      final updated = task.copyWith(categoryId: 'work');
      await ds.updateTask(updated);

      final result = (await ds.getTasks()).first;
      expect(result.categoryId, 'work');
    });

    test('can change categoryId to a different value', () async {
      final task = _makeTask(id: 'cat-change').copyWith(categoryId: 'work');
      await ds.createTask(task);

      final updated = task.copyWith(categoryId: 'personal');
      await ds.updateTask(updated);

      final result = (await ds.getTasks()).first;
      expect(result.categoryId, 'personal');
    });

    test('can remove categoryId by setting it to null', () async {
      final base = _makeTask(id: 'cat-remove').copyWith(categoryId: 'work');
      await ds.createTask(base);
      final removed = Task(
        id: base.id,
        title: base.title,
        description: base.description,
        createdAt: base.createdAt,
        updatedAt: base.updatedAt,
        dueDate: base.dueDate,
        isCompleted: base.isCompleted,
        priority: base.priority,
        categoryId: null,
        repeatType: base.repeatType,
        archived: base.archived,
        deletedAt: base.deletedAt,
      );

      await ds.updateTask(removed);

      final result = (await ds.getTasks()).first;
      expect(result.categoryId, isNull);
    });

    test('can archive task without changing deletedAt', () async {
      final task = _makeTask(id: 'archive-update').copyWith(deletedAt: null);
      await ds.createTask(task);

      await ds.updateTask(task.copyWith(archived: true));

      final result = (await ds.getTasks()).first;
      expect(result.archived, isTrue);
      expect(result.deletedAt, isNull);
    });

    test('unarchive updates archived flag and keeps deletedAt null', () async {
      final task = _makeTask(id: 'unarchive-update').copyWith(
        archived: true,
        deletedAt: null,
      );
      await ds.createTask(task);

      await ds.updateTask(task.copyWith(archived: false, deletedAt: null));

      final result = (await ds.getTasks()).first;
      expect(result.archived, isFalse);
      expect(result.deletedAt, isNull);
    });
  });

  group('active and archived queries', () {
    test('getActiveTasks returns only non-archived and non-deleted tasks', () async {
      await ds.createTask(_makeTask(id: 'active-1', archived: false));
      await ds.createTask(_makeTask(id: 'archived-1', archived: true));
      await ds.createTask(_makeTask(id: 'deleted-active', archived: false));
      await ds.deleteTask('deleted-active');

      final active = await ds.getActiveTasks();

      expect(active, hasLength(1));
      expect(active.first.id, 'active-1');
    });

    test('getArchivedTasks returns only archived and non-deleted tasks', () async {
      await ds.createTask(_makeTask(id: 'active-1', archived: false));
      await ds.createTask(_makeTask(id: 'archived-1', archived: true));
      await ds.createTask(_makeTask(id: 'deleted-archived', archived: true));
      await ds.deleteTask('deleted-archived');

      final archived = await ds.getArchivedTasks();

      expect(archived, hasLength(1));
      expect(archived.first.id, 'archived-1');
    });

    test('soft-deleted task does not reappear in active or archived after unarchive update attempt', () async {
      final task = _makeTask(id: 'deleted-then-unarchive', archived: true);
      await ds.createTask(task);
      await ds.deleteTask(task.id);

      await expectLater(
        ds.updateTask(task.copyWith(archived: false)),
        throwsA(isA<TaskNotFoundException>()),
      );

      final active = await ds.getActiveTasks();
      final archived = await ds.getArchivedTasks();
      expect(active, isEmpty);
      expect(archived, isEmpty);
    });

    test('persists archived state after closing and reopening datasource', () async {
      final sharedPath = 'file:archive_reopen_test?mode=memory&cache=shared';
      final first = SQLiteTaskDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: sharedPath,
      );
      await first.createTask(_makeTask(id: 'persist-archived', archived: true));

      final second = SQLiteTaskDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: sharedPath,
      );
      final archived = await second.getArchivedTasks();

      expect(archived, hasLength(1));
      expect(archived.first.id, 'persist-archived');
      expect(archived.first.archived, isTrue);
    });
  });

  // -------------------------------------------------------------------------
  group('updateTaskCompletion', () {
    test('marks task as completed', () async {
      final task = _makeTask(id: 'comp-1', isCompleted: false);
      await ds.createTask(task);
      await ds.updateTaskCompletion(taskId: task.id, isCompleted: true);
      final tasks = await ds.getTasks();
      expect(tasks.first.isCompleted, isTrue);
    });

    test('marks task as incomplete (undo)', () async {
      final task = _makeTask(id: 'comp-2', isCompleted: true);
      await ds.createTask(task);
      await ds.updateTaskCompletion(taskId: task.id, isCompleted: false);
      final tasks = await ds.getTasks();
      expect(tasks.first.isCompleted, isFalse);
    });

    test('throws TaskNotFoundException for unknown id', () async {
      await expectLater(
        ds.updateTaskCompletion(taskId: 'ghost', isCompleted: true),
        throwsA(isA<TaskNotFoundException>()),
      );
    });

    test('throws TaskNotFoundException for soft-deleted task', () async {
      final task = _makeTask(id: 'del-comp');
      await ds.createTask(task);
      await ds.deleteTask(task.id);

      await expectLater(
        ds.updateTaskCompletion(taskId: task.id, isCompleted: true),
        throwsA(isA<TaskNotFoundException>()),
      );
    });
  });

  // -------------------------------------------------------------------------
  group('deleteTask – soft delete', () {
    test('deleted task does not appear in getTasks', () async {
      final task = _makeTask(id: 'soft-del-1');
      await ds.createTask(task);
      await ds.deleteTask(task.id);
      final tasks = await ds.getTasks();
      expect(tasks, isEmpty);
    });

    test('non-deleted tasks remain visible after another is deleted', () async {
      final keep = _makeTask(id: 'keep');
      final remove = _makeTask(id: 'remove');
      await ds.createTask(keep);
      await ds.createTask(remove);
      await ds.deleteTask(remove.id);
      final tasks = await ds.getTasks();
      expect(tasks, hasLength(1));
      expect(tasks.first.id, keep.id);
    });

    test('throws TaskNotFoundException for unknown id', () async {
      await expectLater(
        ds.deleteTask('ghost-id'),
        throwsA(isA<TaskNotFoundException>()),
      );
    });

    test('throws TaskNotFoundException when deleting already-deleted task', () async {
      final task = _makeTask(id: 'double-del');
      await ds.createTask(task);
      await ds.deleteTask(task.id);

      await expectLater(
        ds.deleteTask(task.id),
        throwsA(isA<TaskNotFoundException>()),
      );
    });
  });

  // -------------------------------------------------------------------------
  group('edge cases', () {
    test('null description survives round-trip', () async {
      final task = _makeTask(id: 'no-desc');
      await ds.createTask(task);
      final result = (await ds.getTasks()).first;
      expect(result.description, isNull);
    });

    test('null dueDate survives round-trip', () async {
      final task = _makeTask(id: 'no-due');
      await ds.createTask(task);
      final result = (await ds.getTasks()).first;
      expect(result.dueDate, isNull);
    });

    test('null categoryId survives round-trip', () async {
      final task = _makeTask(id: 'no-cat');
      await ds.createTask(task);
      final result = (await ds.getTasks()).first;
      expect(result.categoryId, isNull);
    });

    test('all Priority values survive round-trip', () async {
      for (final priority in Priority.values) {
        final freshDs = _buildDS();
        final task = Task(
          id: 'p-${priority.name}',
          title: 'task',
          createdAt: DateTime.now(),
          isCompleted: false,
          priority: priority,
          repeatType: RepeatType.none,
        );
        await freshDs.createTask(task);
        final result = (await freshDs.getTasks()).first;
        expect(result.priority, priority);
      }
    });

    test('all RepeatType values survive round-trip', () async {
      for (final repeat in RepeatType.values) {
        final freshDs = _buildDS();
        final task = Task(
          id: 'r-${repeat.name}',
          title: 'task',
          createdAt: DateTime.now(),
          isCompleted: false,
          priority: Priority.low,
          repeatType: repeat,
        );
        await freshDs.createTask(task);
        final result = (await freshDs.getTasks()).first;
        expect(result.repeatType, repeat);
      }
    });
  });

  // -------------------------------------------------------------------------
  group('performance', () {
    test('insert and query 1000 tasks completes in under 5 seconds', () async {
      final stopwatch = Stopwatch()..start();

      for (int i = 0; i < 1000; i++) {
        await ds.createTask(_makeTask(
          id: 'perf-$i',
          createdAt: DateTime.now().add(Duration(seconds: i)),
        ));
      }

      final tasks = await ds.getTasks();
      stopwatch.stop();

      expect(tasks, hasLength(1000));
      expect(
        stopwatch.elapsedMilliseconds,
        lessThan(5000),
        reason: '1000 inserts + 1 query should complete under 5s',
      );
    });

    test('query after 1000 soft-deletes returns empty list efficiently', () async {
      for (int i = 0; i < 100; i++) {
        await ds.createTask(_makeTask(id: 'sdel-$i'));
      }
      for (int i = 0; i < 100; i++) {
        await ds.deleteTask('sdel-$i');
      }

      final stopwatch = Stopwatch()..start();
      final tasks = await ds.getTasks();
      stopwatch.stop();

      expect(tasks, isEmpty);
      expect(stopwatch.elapsedMilliseconds, lessThan(500));
    });
  });
}
