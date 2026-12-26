import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/onboarding/application/onboarding_recovery_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/application/reminder_notification_scheduler.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_transaction_service.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';

enum BackupRestoreStatus { notCommitted, indeterminate, pending, complete }

final class BackupRestoreResult {
  const BackupRestoreResult(
    this.status, {
    this.error,
    this.cleanupError,
    this.refreshFailed = false,
  });

  final BackupRestoreStatus status;
  final Object? error;
  final Object? cleanupError;
  final bool refreshFailed;
}

final restoreInProgressProvider = StateProvider<bool>((ref) => false);
final restoreRevisionProvider = StateProvider<int>((ref) => 0);
final restoreResultProvider = StateProvider<BackupRestoreResult?>(
  (ref) => null,
);

final restoreBackupProvider = Provider<Future<void> Function(String)>((ref) {
  final orchestrator = ref.read(backupRestoreOrchestratorProvider);
  final result = ref.read(restoreResultProvider.notifier);
  return (source) async {
    result.state = null;
    try {
      result.state = await orchestrator.restore(source);
    } catch (error) {
      ref.read(restoreInProgressProvider.notifier).state = true;
      result.state = BackupRestoreResult(
        BackupRestoreStatus.indeterminate,
        error: error,
      );
    }
  };
});

final backupRestoreStagingServiceProvider =
    Provider<BackupRestoreStagingService>(
      (ref) => BackupRestoreStagingService(),
    );

final backupRestoreTransactionServiceProvider =
    Provider<BackupRestoreTransactionService>(
      (ref) => BackupRestoreTransactionService(
        ref.read(backupRestoreStagingServiceProvider),
      ),
    );

final restoreStateRefresherProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    ref.invalidate(tasksProvider);
    ref.invalidate(activeTasksProvider);
    ref.invalidate(archivedTasksProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(activeNotesProvider);
    ref.invalidate(unfilteredActiveNotesProvider);
    ref.invalidate(archivedNotesProvider);
    ref.invalidate(allNotesProvider);
    ref.invalidate(notesProvider);
    ref.invalidate(remindersProvider);
    ref.invalidate(userSettingsProvider);
    ref.invalidate(onboardingRecoveryProvider);
    ref.invalidate(insightsPeriodResultProvider);
    ref.read(restoreRevisionProvider.notifier).state++;
    await Future.wait([
      ref.read(tasksProvider.future),
      ref.read(activeTasksProvider.future),
      ref.read(archivedTasksProvider.future),
      ref.read(categoriesProvider.future),
      ref.read(activeNotesProvider.future),
      ref.read(unfilteredActiveNotesProvider.future),
      ref.read(archivedNotesProvider.future),
      ref.read(allNotesProvider.future),
      ref.read(notesProvider.future),
      ref.read(remindersProvider.future),
      ref.read(userSettingsProvider.future),
      ref.read(insightsPeriodResultProvider.future),
    ]);
  };
});

final backupRestoreOrchestratorProvider = Provider<BackupRestoreOrchestrator>((
  ref,
) {
  return BackupRestoreOrchestrator(
    staging: ref.read(backupRestoreStagingServiceProvider),
    transaction: ref.read(backupRestoreTransactionServiceProvider),
    scheduler: ref.read(reminderNotificationSchedulerProvider),
    setInProgress: (value) =>
        ref.read(restoreInProgressProvider.notifier).state = value,
    refreshState: ref.read(restoreStateRefresherProvider),
  );
});

/// Coordinates restoration and state refresh.
final class BackupRestoreOrchestrator {
  BackupRestoreOrchestrator({
    required this.staging,
    required this.transaction,
    required this.scheduler,
    required this.setInProgress,
    required this.refreshState,
  });

  final BackupRestoreStagingService staging;
  final BackupRestoreTransactionService transaction;
  final ReminderNotificationScheduler scheduler;
  final void Function(bool) setInProgress;
  final Future<void> Function() refreshState;
  bool _running = false;

  Future<BackupRestoreResult> restore(String source) async {
    if (_running) throw StateError('Backup restore is already running');
    final validation = const BackupValidator().validate(source);
    final document = validation.document;
    if (document == null) {
      return BackupRestoreResult(
        BackupRestoreStatus.notCommitted,
        error: validation.error,
      );
    }
    if (document.version != 2) {
      return BackupRestoreResult(
        BackupRestoreStatus.notCommitted,
        error: StateError('Version 1 has unknown onboarding and Analytics'),
      );
    }
    _running = true;
    String? stagingId;
    var status = BackupRestoreStatus.notCommitted;
    Object? error;
    Object? cleanupError;
    var committed = false;
    var stateSafe = true;
    try {
      final prepared = await staging.prepare(document);
      stagingId = prepared.id;
      setInProgress(true);
      try {
        await scheduler.runSerialized(() => transaction.apply(prepared.id));
        committed = true;
      } on BackupApplyException catch (failure) {
        if (failure.outcome == BackupApplyOutcome.committed) {
          committed = true;
          error = failure;
        } else {
          status = failure.outcome == BackupApplyOutcome.indeterminate
              ? BackupRestoreStatus.indeterminate
              : BackupRestoreStatus.notCommitted;
          error = failure;
        }
      }
      if (committed) {
        status = BackupRestoreStatus.pending;
        try {
          await refreshState();
        } catch (failure) {
          stateSafe = false;
          error ??= failure;
        }
        if (stateSafe) {
          try {
            await scheduler.reconcilePendingRestore();
            status = BackupRestoreStatus.complete;
          } catch (failure) {
            error ??= failure;
          }
        }
      }
    } catch (failure) {
      error ??= failure;
    } finally {
      if (stagingId != null) {
        try {
          await staging.delete(stagingId);
        } catch (failure) {
          cleanupError = failure;
        }
      }
      if (stateSafe && status != BackupRestoreStatus.indeterminate) {
        setInProgress(false);
      }
      _running = false;
    }
    return BackupRestoreResult(
      status,
      error: error,
      cleanupError: cleanupError,
      refreshFailed: !stateSafe,
    );
  }
}
