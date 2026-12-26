import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/database/sqlite_operation_gate.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:uuid/uuid.dart';

final settingsLocalDataSourceProvider = Provider<SettingsLocalDataSource>(
  (ref) => SQLiteSettingsLocalDataSource(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepositoryImpl(
    dataSource: ref.watch(settingsLocalDataSourceProvider),
  ),
);

class SettingsController extends AsyncNotifier<UserSettings> {
  Future<void> _pendingUpdate = Future.value();

  @override
  Future<UserSettings> build() =>
      ref.watch(settingsRepositoryProvider).getSettings();

  Future<UserSettings> _persistSettings(UserSettings settings) async {
    final previous = state;
    state = const AsyncLoading<UserSettings>().copyWithPrevious(previous);
    try {
      await ref.read(settingsRepositoryProvider).saveSettings(settings);
      return settings;
    } catch (error, stackTrace) {
      state = AsyncError<UserSettings>(
        error,
        stackTrace,
      ).copyWithPrevious(previous);
      rethrow;
    }
  }

  Future<void> _enqueue(Future<UserSettings?> Function() operation) {
    final pending = _pendingUpdate;
    final persisted = SqliteOperationGate.shared.run(
      () => pending.then((_) => operation()),
    );
    final result = persisted.then((settings) {
      if (settings != null) state = AsyncData(settings);
    });
    // Keep the queue usable after a failure; the caller still receives result.
    _pendingUpdate = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<void> saveSettings(UserSettings settings) =>
      _enqueue(() => _persistSettings(settings));

  void _checkOnboardingGeneration(UserSettings current, int expected) {
    if (current.dataGeneration != expected) {
      throw StaleDataException(expected, current.dataGeneration);
    }
  }

  Future<void> updateOnboardingProgress({
    required OnboardingStage stage,
    int? welcomePage,
    String? clearMissingTaskId,
    int dataGeneration = 0,
  }) => _enqueue(() async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    _checkOnboardingGeneration(current, dataGeneration);
    if (stage.index < current.onboardingStage.index) return null;
    return _persistSettings(
      current.copyWith(
        onboardingStage: stage,
        onboardingWelcomePage: welcomePage,
        clearOnboardingTaskId:
            clearMissingTaskId != null &&
            clearMissingTaskId == current.onboardingTaskId,
      ),
    );
  });

  Future<void> returnToOnboardingTask({int dataGeneration = 0}) => _enqueue(
    () async {
      final current = await ref.read(settingsRepositoryProvider).getSettings();
      _checkOnboardingGeneration(current, dataGeneration);
      if (current.hasCompletedOnboarding ||
          current.onboardingStage == OnboardingStage.taskReview) {
        return null;
      }
      if (current.onboardingStage != OnboardingStage.task &&
          current.onboardingStage != OnboardingStage.reminder) {
        throw StateError('Cannot return to the onboarding task from this step');
      }
      return _persistSettings(
        current.copyWith(onboardingStage: OnboardingStage.taskReview),
      );
    },
  );

  Future<String> reserveOnboardingEntity({
    required bool task,
    int dataGeneration = 0,
  }) async {
    late String id;
    await _enqueue(() async {
      final current = await ref.read(settingsRepositoryProvider).getSettings();
      _checkOnboardingGeneration(current, dataGeneration);
      final existing = task
          ? current.onboardingTaskId
          : current.onboardingReminderId;
      if (existing != null) {
        id = existing;
        return null;
      }
      id = const Uuid().v4();
      return _persistSettings(
        task
            ? current.copyWith(onboardingTaskId: id)
            : current.copyWith(
                onboardingStage: OnboardingStage.reminder,
                onboardingReminderId: id,
              ),
      );
    });
    return id;
  }

  Future<String> replaceOnboardingEntityReservation({
    required bool task,
    required String expectedId,
    int dataGeneration = 0,
  }) async {
    late String id;
    await _enqueue(() async {
      final current = await ref.read(settingsRepositoryProvider).getSettings();
      _checkOnboardingGeneration(current, dataGeneration);
      final existing = task
          ? current.onboardingTaskId
          : current.onboardingReminderId;
      if (existing != null && existing != expectedId) {
        id = existing;
        return null;
      }
      id = const Uuid().v4();
      return _persistSettings(
        task
            ? current.copyWith(onboardingTaskId: id)
            : current.copyWith(onboardingReminderId: id),
      );
    });
    return id;
  }

  Future<void> updateUserGoal(UserGoalSelection? goal) {
    final generation = state.valueOrNull?.dataGeneration;
    return _enqueue(() async {
      final current = state.valueOrNull ?? await future;
      if (generation != null) _checkOnboardingGeneration(current, generation);
      if (current.userGoal == goal) return null;
      return _persistSettings(
        current.copyWith(userGoal: goal, clearUserGoal: goal == null),
      );
    });
  }

  Future<void> completeOnboarding({
    DateTime? now,
    String? clearMissingReminderId,
    int dataGeneration = 0,
  }) => _enqueue(() async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    _checkOnboardingGeneration(current, dataGeneration);
    if (current.hasCompletedOnboarding) return null;
    final localNow = (now ?? DateTime.now()).toLocal();
    return _persistSettings(
      current.copyWith(
        hasCompletedOnboarding: true,
        clearOnboardingReminderId:
            clearMissingReminderId != null &&
            clearMissingReminderId == current.onboardingReminderId,
        firstWeekStartDate:
            current.firstWeekStartDate ??
            DateTime.utc(localNow.year, localNow.month, localNow.day),
      ),
    );
  });

  Future<void> dismissFirstWeekSuggestion(FirstWeekSuggestion suggestion) {
    final generation = state.valueOrNull?.dataGeneration;
    return _enqueue(() async {
      final current = state.valueOrNull ?? await future;
      if (generation != null) {
        _checkOnboardingGeneration(current, generation);
      }
      if (current.hasDismissedFirstWeekSuggestion(suggestion)) return null;
      return _persistSettings(
        current.copyWith(
          dismissedFirstWeekSuggestions:
              current.dismissedFirstWeekSuggestions | suggestion.bit,
        ),
      );
    });
  }

  Future<void> updateSettings({
    ThemePreference? themePreference,
    AccentColorPreference? accentColor,
    bool? notificationsEnabled,
    String? language,
    bool? hasCompletedOnboarding,
  }) {
    final generation = state.valueOrNull?.dataGeneration;
    return _enqueue(() async {
      final current = state.valueOrNull ?? await future;
      if (generation != null) _checkOnboardingGeneration(current, generation);
      final updated = current.copyWith(
        themePreference: themePreference,
        accentColor: accentColor,
        notificationsEnabled: notificationsEnabled,
        language: language,
        hasCompletedOnboarding: hasCompletedOnboarding,
      );
      if (updated.themePreference == current.themePreference &&
          updated.accentColor == current.accentColor &&
          updated.notificationsEnabled == current.notificationsEnabled &&
          updated.language == current.language &&
          updated.hasCompletedOnboarding == current.hasCompletedOnboarding) {
        return null;
      }
      return _persistSettings(updated);
    });
  }
}
