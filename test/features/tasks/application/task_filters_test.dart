import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/tasks/application/task_filters.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

Task _task({
  String id = 'task',
  bool completed = false,
  bool archived = false,
  DateTime? dueDate,
  Priority priority = Priority.medium,
  String? categoryId,
  DateTime? deletedAt,
  RepeatType repeatType = RepeatType.none,
}) {
  return Task(
    id: id,
    title: id,
    createdAt: DateTime(2026, 6, 14),
    dueDate: dueDate,
    isCompleted: completed,
    priority: priority,
    categoryId: categoryId,
    repeatType: repeatType,
    archived: archived,
    deletedAt: deletedAt,
  );
}

void main() {
  group('TaskFilters', () {
    test(
      'default filters show all active tasks but not archived or deleted',
      () {
        final tasks = [
          _task(id: 'pending'),
          _task(id: 'completed', completed: true),
          _task(id: 'archived', archived: true),
          _task(id: 'deleted', deletedAt: DateTime(2026, 6, 14)),
        ];

        expect(const TaskFilters().applyTo(tasks).map((task) => task.id), [
          'pending',
          'completed',
        ]);
        expect(const TaskFilters().hasActiveFilters, isFalse);
        expect(const TaskFilters().activeFilterCount, 0);
      },
    );

    test('filters by lifecycle status and priority', () {
      final tasks = [
        _task(id: 'pending-urgent', priority: Priority.urgent),
        _task(
          id: 'completed-urgent',
          completed: true,
          priority: Priority.urgent,
        ),
        _task(id: 'pending-low', priority: Priority.low),
        _task(id: 'archived-urgent', archived: true, priority: Priority.urgent),
      ];

      expect(
        const TaskFilters(
          status: TaskStatusFilter.pending,
          priority: Priority.urgent,
        ).applyTo(tasks).map((task) => task.id),
        ['pending-urgent'],
      );
      expect(
        const TaskFilters(
          status: TaskStatusFilter.completed,
        ).applyTo(tasks).map((task) => task.id),
        ['completed-urgent'],
      );
      expect(
        const TaskFilters(
          status: TaskStatusFilter.archived,
        ).applyTo(tasks).map((task) => task.id),
        ['archived-urgent'],
      );
    });

    test('combines category and uncategorized selection correctly', () {
      final tasks = [
        _task(id: 'work', categoryId: 'work'),
        _task(id: 'personal', categoryId: 'personal'),
        _task(id: 'none'),
      ];

      expect(
        const TaskFilters(
          categoryId: 'work',
        ).applyTo(tasks).map((task) => task.id),
        ['work'],
      );
      expect(
        const TaskFilters(
          uncategorizedOnly: true,
        ).applyTo(tasks).map((task) => task.id),
        ['none'],
      );
    });

    test('combines status, priority, category, and due date', () {
      final now = DateTime(2026, 6, 14, 23, 45);
      final tasks = [
        _task(
          id: 'match',
          dueDate: DateTime(2026, 6, 14, 8),
          priority: Priority.high,
          categoryId: 'work',
        ),
        _task(
          id: 'wrong-category',
          dueDate: DateTime(2026, 6, 14),
          priority: Priority.high,
          categoryId: 'personal',
        ),
        _task(
          id: 'wrong-date',
          dueDate: DateTime(2026, 6, 15),
          priority: Priority.high,
          categoryId: 'work',
        ),
        _task(
          id: 'wrong-status',
          completed: true,
          dueDate: DateTime(2026, 6, 14),
          priority: Priority.high,
          categoryId: 'work',
        ),
      ];

      expect(
        TaskFilters(
          status: TaskStatusFilter.pending,
          priority: Priority.high,
          categoryId: 'work',
          date: TaskDateFilter.today,
        ).applyTo(tasks, now: now).map((task) => task.id),
        ['match'],
      );
    });

    test('does not alter recurring task eligibility', () {
      final recurring = _task(
        id: 'recurring',
        dueDate: DateTime(2026, 6, 14),
        priority: Priority.high,
        repeatType: RepeatType.monthly,
      );

      expect(
        TaskFilters(
          status: TaskStatusFilter.pending,
          priority: Priority.high,
          date: TaskDateFilter.today,
        ).applyTo([recurring], now: DateTime(2026, 6, 14)),
        [recurring],
      );
    });

    test('uses local calendar-day boundaries for date presets', () {
      final now = DateTime(2026, 6, 14, 23, 59);
      final tasks = [
        _task(id: 'yesterday', dueDate: DateTime(2026, 6, 13, 23, 59)),
        _task(id: 'today', dueDate: DateTime(2026, 6, 14, 23, 59)),
        _task(id: 'tomorrow', dueDate: DateTime(2026, 6, 15)),
        _task(id: 'monday', dueDate: DateTime(2026, 6, 8)),
        _task(id: 'next-monday', dueDate: DateTime(2026, 6, 15)),
        _task(id: 'no-date'),
        _task(
          id: 'completed-yesterday',
          completed: true,
          dueDate: DateTime(2026, 6, 13),
        ),
      ];

      expect(
        TaskFilters(
          date: TaskDateFilter.today,
          status: TaskStatusFilter.pending,
        ).applyTo(tasks, now: now).map((task) => task.id),
        ['today'],
      );
      expect(
        TaskFilters(
          date: TaskDateFilter.tomorrow,
          status: TaskStatusFilter.pending,
        ).applyTo(tasks, now: now).map((task) => task.id),
        ['tomorrow', 'next-monday'],
      );
      expect(
        TaskFilters(
          date: TaskDateFilter.thisWeek,
          status: TaskStatusFilter.pending,
        ).applyTo(tasks, now: now).map((task) => task.id),
        ['yesterday', 'today', 'monday'],
      );
      expect(
        TaskFilters(
          date: TaskDateFilter.upcoming,
          status: TaskStatusFilter.pending,
        ).applyTo(tasks, now: now).map((task) => task.id),
        ['tomorrow', 'next-monday'],
      );
      expect(
        TaskFilters(
          date: TaskDateFilter.overdue,
          status: TaskStatusFilter.active,
        ).applyTo(tasks, now: now).map((task) => task.id),
        ['yesterday', 'monday'],
      );
    });

    test('custom date range includes both local endpoints', () {
      final tasks = [
        _task(id: 'before', dueDate: DateTime(2026, 6, 13, 23, 59)),
        _task(id: 'start', dueDate: DateTime(2026, 6, 14, 20)),
        _task(id: 'end', dueDate: DateTime(2026, 6, 16, 23, 59)),
        _task(id: 'after', dueDate: DateTime(2026, 6, 17)),
      ];
      final filters = TaskFilters(
        date: TaskDateFilter.custom,
        customStartDate: DateTime(2026, 6, 14, 12),
        customEndDate: DateTime(2026, 6, 16, 1),
      );

      expect(filters.applyTo(tasks).map((task) => task.id), ['start', 'end']);
    });

    test('reports active filters and preserves them when changing status', () {
      const filters = TaskFilters(
        priority: Priority.high,
        categoryId: 'work',
        date: TaskDateFilter.today,
      );

      expect(filters.hasActiveFilters, isTrue);
      expect(filters.activeFilterCount, 3);
      expect(
        filters.copyWith(status: TaskStatusFilter.completed).priority,
        Priority.high,
      );
      expect(
        filters.copyWith(status: TaskStatusFilter.completed).categoryId,
        'work',
      );
      expect(
        filters.copyWith(status: TaskStatusFilter.completed).date,
        TaskDateFilter.today,
      );
    });
  });
}
