import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/insights/domain/services/insights_calculator.dart';
import 'package:nuvora/features/insights/domain/services/task_recommendation_service.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/domain/services/note_metrics_calculator.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

Task _task({
  required String id,
  bool completed = false,
  Priority priority = Priority.medium,
  DateTime? updatedAt,
  DateTime? dueDate,
}) {
  return Task(
    id: id,
    title: id,
    createdAt: DateTime(2026, 6, 1),
    updatedAt: updatedAt,
    dueDate: dueDate,
    isCompleted: completed,
    priority: priority,
    repeatType: RepeatType.none,
  );
}

Note _note({required String id, required DateTime createdAt}) {
  return Note(
    id: id,
    title: id,
    content: id,
    createdAt: createdAt,
    isPinned: false,
  );
}

Reminder _reminder({required String id, required bool active}) {
  return Reminder(
    id: id,
    title: id,
    scheduledAt: DateTime(2026, 6, 20),
    type: ReminderType.task,
    isActive: active,
    createdAt: DateTime(2026, 6, 1),
  );
}

void main() {
  const calculator = InsightsCalculator();

  test('returns stable zero metrics for empty collections', () {
    final metrics = calculator.calculate(
      tasks: const [],
      notes: const [],
      reminders: const [],
      now: DateTime(2026, 6, 16, 12),
    );

    expect(metrics.totalTasks, 0);
    expect(metrics.completedTasks, 0);
    expect(metrics.pendingTasks, 0);
    expect(metrics.completionRate, 0);
    expect(metrics.productivityScore, 0);
    expect(metrics.totalReminders, 0);
    expect(metrics.activeReminders, 0);
    expect(metrics.inactiveReminders, 0);
    expect(metrics.hasAnyData, isFalse);
    expect(metrics.weeklyBars, List<double>.filled(7, 0));
  });

  test('calculates existing task and note metrics and reminder totals', () {
    final now = DateTime(2026, 6, 16, 12);
    final tasks = [
      _task(
        id: 'completed-today',
        completed: true,
        updatedAt: DateTime(2026, 6, 16, 9),
      ),
      _task(
        id: 'completed-last-week',
        completed: true,
        updatedAt: DateTime(2026, 6, 14, 12),
      ),
      _task(id: 'pending', dueDate: DateTime(2026, 6, 15)),
    ];
    final notes = [
      _note(id: 'this-week', createdAt: DateTime(2026, 6, 15, 18)),
      _note(id: 'last-week', createdAt: DateTime(2026, 6, 14, 12)),
    ];
    final reminders = [
      _reminder(id: 'active', active: true),
      _reminder(id: 'inactive', active: false),
      _reminder(id: 'archived', active: true).copyWith(archived: true),
      _reminder(
        id: 'deleted',
        active: true,
      ).copyWith(deletedAt: DateTime(2026, 6, 16, 10)),
    ];

    final metrics = calculator.calculate(
      tasks: tasks,
      notes: notes,
      reminders: reminders,
      now: now,
    );

    expect(metrics.totalTasks, 3);
    expect(metrics.completedTasks, 2);
    expect(metrics.pendingTasks, 1);
    expect(metrics.completionRate, closeTo(2 / 3, 0.0001));
    expect(metrics.productivityScore, 24);
    expect(metrics.consistencyLevel, 'Low consistency');
    expect(metrics.completedThisWeek, 1);
    expect(metrics.createdNotesThisWeek, 1);
    expect(metrics.weeklyProductivity, 54);
    expect(metrics.currentStreakDays, 1);
    expect(metrics.bestStreakDays, 1);
    expect(metrics.totalSignals, 5);
    expect(metrics.totalReminders, 2);
    expect(metrics.activeReminders, 1);
    expect(metrics.inactiveReminders, 1);
    expect(metrics.weeklyBars, hasLength(7));
    expect(metrics.hasAnyData, isTrue);
  });

  test(
    'counts notes from Monday midnight through now, excluding future notes',
    () {
      final now = DateTime(2026, 6, 15, 12);
      final notes = [
        _note(id: 'monday-morning', createdAt: DateTime(2026, 6, 15, 9)),
        _note(id: 'previous-week', createdAt: DateTime(2026, 6, 14, 23, 59)),
        _note(id: 'future-this-week', createdAt: DateTime(2026, 6, 16, 9)),
      ];

      final metrics = calculator.calculate(
        tasks: const [],
        notes: notes,
        reminders: const [],
        now: now,
      );

      expect(metrics.createdNotesThisWeek, 1);
    },
  );

  test('uses a deterministic strict cutoff for recent notes', () {
    final now = DateTime(2026, 6, 16, 12);
    final notes = [
      _note(id: 'inside-window', createdAt: DateTime(2026, 6, 10)),
      _note(id: 'at-cutoff', createdAt: DateTime(2026, 6, 9, 12)),
      _note(id: 'outside-window', createdAt: DateTime(2026, 6, 9, 11)),
    ];

    expect(
      const NoteMetricsCalculator().getRecentNotesCount(notes, now: now),
      1,
    );
  });

  test(
    'recommends high priority tasks before overdue normal priority tasks',
    () {
      final now = DateTime(2026, 6, 16, 12);
      final overdue = _task(id: 'overdue', dueDate: DateTime(2026, 6, 15));
      final highPriority = _task(
        id: 'high',
        priority: Priority.high,
        dueDate: DateTime(2026, 6, 20),
      );

      expect(
        const TaskRecommendationService().recommendTask([
          overdue,
          highPriority,
        ], now: now),
        same(highPriority),
      );
    },
  );
}
