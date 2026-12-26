import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/insights/application/controllers/insights_provider.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

void main() {
  test(
    'snapshot reloads cached empty inputs before calculating metrics',
    () async {
      final repository = _MemorySnapshotRepository();
      final now = DateTime.now();
      var tasks = <Task>[];
      final container = ProviderContainer(
        overrides: [
          tasksProvider.overrideWith((ref) async => tasks),
          unfilteredActiveNotesProvider.overrideWith((ref) async => <Note>[]),
          remindersProvider.overrideWith((ref) async => <Reminder>[]),
          insightsSnapshotRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      expect(
        (await container.read(insightsMetricsProvider.future)).totalTasks,
        0,
      );
      tasks = [
        Task(
          id: 'new',
          title: 'New',
          createdAt: now,
          isCompleted: false,
          priority: Priority.medium,
          repeatType: RepeatType.none,
        ),
      ];
      await container
          .read(insightsSnapshotControllerProvider)
          .captureDailySnapshot(capturedAt: now);
      expect(repository.snapshots.single.totalTasks, 1);
    },
  );

  test(
    'uses the existing Tasks, Notes and Reminders insights metrics',
    () async {
      final repository = _MemorySnapshotRepository();
      final now = DateTime.now();
      final container = ProviderContainer(
        overrides: [
          tasksProvider.overrideWith(
            (ref) async => [
              Task(
                id: 'completed',
                title: 'Completed',
                createdAt: now,
                updatedAt: now,
                isCompleted: true,
                priority: Priority.medium,
                repeatType: RepeatType.none,
              ),
              Task(
                id: 'pending',
                title: 'Pending',
                createdAt: now,
                isCompleted: false,
                priority: Priority.medium,
                repeatType: RepeatType.none,
              ),
            ],
          ),
          notesProvider.overrideWith(
            (ref) async => [
              Note(
                id: 'matching-note',
                title: 'Matching',
                content: 'Matches the active search',
                createdAt: now,
                isPinned: false,
              ),
            ],
          ),
          unfilteredActiveNotesProvider.overrideWith(
            (ref) async => [
              Note(
                id: 'matching-note',
                title: 'Matching',
                content: 'Matches the active search',
                createdAt: now,
                isPinned: false,
              ),
              Note(
                id: 'other-note',
                title: 'Other',
                content: 'Does not match the active search',
                createdAt: now,
                isPinned: false,
              ),
            ],
          ),
          remindersProvider.overrideWith(
            (ref) async => [
              Reminder(
                id: 'reminder',
                title: 'Reminder',
                scheduledAt: now,
                type: ReminderType.task,
                isActive: true,
                createdAt: now,
              ),
            ],
          ),
          insightsSnapshotRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(insightsSnapshotControllerProvider)
          .captureDailySnapshot(capturedAt: now);

      final snapshot = repository.snapshots.single;
      expect(snapshot.totalTasks, 2);
      expect(snapshot.completedTasks, 1);
      expect(snapshot.pendingTasks, 1);
      expect(snapshot.totalNotes, 2);
      expect(snapshot.totalReminders, 1);
      expect(snapshot.activeReminders, 1);
    },
  );
}

class _MemorySnapshotRepository implements InsightsSnapshotRepository {
  final List<InsightsSnapshot> snapshots = [];

  @override
  Future<int> getDataGeneration() async => 0;

  @override
  Future<bool> saveIfAbsent(
    InsightsSnapshot snapshot, {
    int dataGeneration = 0,
  }) async {
    if (snapshots.any((saved) => saved.periodDate == snapshot.periodDate)) {
      return false;
    }
    snapshots.add(snapshot);
    return true;
  }

  @override
  Future<InsightsSnapshot?> getForPeriodDate(String periodDate) async {
    for (final snapshot in snapshots) {
      if (snapshot.periodDate == periodDate) return snapshot;
    }
    return null;
  }

  @override
  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  }) async {
    return snapshots;
  }
}
