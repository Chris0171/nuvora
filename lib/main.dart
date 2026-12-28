import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/core/navigation/main_shell.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/insights/application/controllers/insights_period_provider.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/onboarding/application/onboarding_recovery_provider.dart';
import 'package:nuvora/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:nuvora/features/onboarding/presentation/screens/first_task_screen.dart';
import 'package:nuvora/features/onboarding/presentation/screens/first_reminder_screen.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_orchestrator.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NuvoraDatabase.shared.initialize();

  final container = ProviderContainer();
  try {
    await container
        .read(reminderNotificationSchedulerProvider)
        .initializeForStartup();
  } catch (error, stack) {
    const AppLogger(
      'main',
    ).error('Pending restore notification reconciliation failed', error, stack);
  }

  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  static const bool _isTestEnvironment = bool.fromEnvironment('FLUTTER_TEST');
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  bool _savingOnboarding = false;
  late final ProviderSubscription<AsyncValue<NotificationPermissionStatus>>
  _permissionSubscription;
  late final ProviderSubscription<AsyncValue<UserSettings>>
  _settingsSubscription;
  late final ProviderSubscription<BackupRestoreResult?> _restoreSubscription;
  NotificationPermissionStatus? _lastPermission;
  bool _refreshPending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreSubscription = ref.listenManual(restoreResultProvider, (_, result) {
      if (result == null) return;
      if (result.error != null) {
        const AppLogger(
          'main',
        ).error('Backup restore reported an error', result.error!);
      }
      if (result.cleanupError != null) {
        const AppLogger(
          'main',
        ).error('Backup staging cleanup failed', result.cleanupError!);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final messenger = _messengerKey.currentState;
        if (messenger == null) return;
        final strings = AppLocalizations.of(messenger.context)!;
        final message = switch (result.status) {
          BackupRestoreStatus.complete => strings.settingsRestoreComplete,
          BackupRestoreStatus.pending when result.refreshFailed =>
            strings.settingsRestoreRefreshFailed,
          BackupRestoreStatus.pending => strings.settingsRestorePending,
          BackupRestoreStatus.notCommitted => strings.settingsRestoreFailed,
          BackupRestoreStatus.indeterminate => strings.settingsRestoreUncertain,
        };
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              result.cleanupError == null
                  ? message
                  : strings.settingsRestoreCleanupFailed(message),
            ),
          ),
        );
      });
    });
    _settingsSubscription = ref.listenManual(userSettingsProvider, (
      previous,
      next,
    ) {
      if (next.hasError) {
        const AppLogger(
          'main',
        ).error('Could not load user settings', next.error!, next.stackTrace);
      }
      final previousLanguage = previous?.valueOrNull?.language;
      final nextLanguage = next.valueOrNull?.language;
      if (nextLanguage != null && previousLanguage != nextLanguage) {
        unawaited(_updateNotificationChannelLanguage(nextLanguage));
      }
      final previousEnabled = previous?.valueOrNull?.notificationsEnabled;
      final nextEnabled = next.valueOrNull?.notificationsEnabled;
      if (previousEnabled != null &&
          nextEnabled != null &&
          previousEnabled != nextEnabled) {
        unawaited(_synchronizeReminders());
      }
    }, fireImmediately: true);
    _permissionSubscription = ref.listenManual(notificationPermissionProvider, (
      previous,
      next,
    ) {
      if (!next.isLoading && next.asData != null) {
        final status = next.asData!.value;
        if (_lastPermission != status || _refreshPending) {
          final forceReschedule = _lastPermission != null;
          _lastPermission = status;
          _refreshPending = false;
          unawaited(_synchronizeReminders(forceReschedule: forceReschedule));
        }
      } else if (next.hasError) {
        const AppLogger('main').error(
          'Could not check notification permission',
          next.error!,
          next.stackTrace,
        );
      }
    }, fireImmediately: true);
    if (!_isTestEnvironment) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_captureDailyInsightsSnapshot());
        }
      });
    }
  }

  Future<void> _updateNotificationChannelLanguage(String language) async {
    try {
      await NotificationService().updateChannelLanguage(language);
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not update notification channel language', error, stack);
    }
  }

  Future<void> _captureDailyInsightsSnapshot() async {
    try {
      await ref.read(insightsSnapshotControllerProvider).captureDailySnapshot();
      ref.invalidate(insightsPeriodResultProvider);
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not generate daily Analytics snapshot', error, stack);
    }
  }

  Future<void> _synchronizeReminders({bool forceReschedule = true}) async {
    try {
      await ref
          .read(reminderNotificationSchedulerProvider)
          .synchronize(forceReschedule: forceReschedule);
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not synchronize reminder notifications', error, stack);
    }
  }

  Future<void> _completeOnboarding(int dataGeneration) async {
    if (_savingOnboarding) return;
    _savingOnboarding = true;
    try {
      await ref
          .read(onboardingCreationProvider)
          .finishOnboarding(dataGeneration: dataGeneration);
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not save onboarding state', error, stack);
      if (mounted) {
        _showOnboardingSaveError();
      }
    } finally {
      _savingOnboarding = false;
    }
  }

  Future<void> _finishFirstTask(int dataGeneration) async {
    try {
      await ref
          .read(onboardingCreationProvider)
          .finishTaskStep(dataGeneration: dataGeneration);
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not save onboarding progress', error, stack);
      if (mounted) {
        _showOnboardingSaveError();
      }
    }
  }

  Future<void> _returnToFirstTask(int dataGeneration) async {
    try {
      await ref
          .read(userSettingsProvider.notifier)
          .returnToOnboardingTask(dataGeneration: dataGeneration);
      if (mounted) ref.invalidate(onboardingRecoveryProvider);
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not save onboarding progress', error, stack);
      if (mounted) {
        _showOnboardingSaveError();
      }
    }
  }

  Future<void> _updateOnboardingProgress(
    OnboardingStage stage, {
    int? welcomePage,
    required int dataGeneration,
  }) async {
    try {
      await ref
          .read(userSettingsProvider.notifier)
          .updateOnboardingProgress(
            stage: stage,
            welcomePage: welcomePage,
            dataGeneration: dataGeneration,
          );
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not save onboarding progress', error, stack);
      if (mounted) {
        _showOnboardingSaveError();
      }
    }
  }

  void _showOnboardingSaveError() {
    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(messenger.context)!.onboardingProgressSaveError,
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPending = true;
      ref.invalidate(notificationPermissionProvider);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settingsSubscription.close();
    _restoreSubscription.close();
    _permissionSubscription.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restoring = ref.watch(restoreInProgressProvider);
    final restoreResult = ref.watch(restoreResultProvider);
    final restoreRevision = ref.watch(restoreRevisionProvider);
    final settingsAsync = ref.watch(userSettingsProvider);
    final settings = settingsAsync.valueOrNull;
    final recovery = settings != null && !settings.hasCompletedOnboarding
        ? ref.watch(onboardingRecoveryProvider)
        : null;
    final themePreference = settings?.themePreference ?? ThemePreference.system;
    final themeMode = switch (themePreference) {
      ThemePreference.system => ThemeMode.system,
      ThemePreference.light => ThemeMode.light,
      ThemePreference.dark => ThemeMode.dark,
    };
    final seedColor = Color(
      settings?.accentColor.seedColorValue ??
          AccentColorPreference.blue.seedColorValue,
    );

    return MaterialApp(
      title: 'Nuvora',
      locale: Locale(settings?.language == 'en' ? 'en' : 'es'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildAppTheme(seedColor: seedColor),
      darkTheme: buildDarkAppTheme(seedColor: seedColor),
      themeMode: themeMode,
      scaffoldMessengerKey: _messengerKey,
      home: restoring
          ? Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child:
                      restoreResult?.status ==
                              BackupRestoreStatus.indeterminate ||
                          (restoreResult?.refreshFailed ?? false)
                      ? Text(
                          AppLocalizations.of(
                            context,
                          )!.settingsRestoreNeedsAttention,
                        )
                      : CircularProgressIndicator(
                          semanticsLabel: AppLocalizations.of(
                            context,
                          )!.settingsRestoring,
                        ),
                ),
              ),
            )
          : settings == null
          ? settingsAsync.hasError
                ? Builder(
                    builder: (context) => Scaffold(
                      body: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.settingsLoadError,
                            ),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(userSettingsProvider),
                              child: Text(AppLocalizations.of(context)!.retry),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : Builder(
                    builder: (context) => Scaffold(
                      body: Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: AppLocalizations.of(
                            context,
                          )!.settingsLoadingLabel,
                        ),
                      ),
                    ),
                  )
          : settings.hasCompletedOnboarding
          ? AppShell(key: ValueKey(restoreRevision))
          : recovery!.when(
              loading: () => Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: AppLocalizations.of(
                        context,
                      )!.onboardingRecoveryLoading,
                    ),
                  ),
                ),
              ),
              error: (error, stack) => Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppLocalizations.of(context)!.onboardingRecoveryError,
                        ),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(onboardingRecoveryProvider),
                          child: Text(
                            AppLocalizations.of(context)!.calendarTryAgain,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              data: (progress) => switch (settings.onboardingStage ==
                          OnboardingStage.task &&
                      settings.onboardingTaskId != null &&
                      settings.onboardingTaskId == progress.taskId &&
                      progress.stage == OnboardingStage.reminder
                  ? OnboardingStage.reminder
                  : settings.onboardingStage) {
                OnboardingStage.reminder => FirstReminderScreen(
                  key: ValueKey(
                    'onboarding-reminder-${settings.dataGeneration}',
                  ),
                  onFinish: () => _completeOnboarding(settings.dataGeneration),
                  onBack: () => _returnToFirstTask(settings.dataGeneration),
                  onCreate: (reminder) => ref
                      .read(onboardingCreationProvider)
                      .createReminder(
                        reminder,
                        dataGeneration: settings.dataGeneration,
                      ),
                  reminderExists: ref
                      .read(onboardingCreationProvider)
                      .reminderExists,
                  initialReminderCreated:
                      settings.onboardingReminderId != null &&
                      settings.onboardingReminderId == progress.reminderId &&
                      progress.reminderExists,
                ),
                OnboardingStage.task ||
                OnboardingStage.taskReview => FirstTaskScreen(
                  key: ValueKey('onboarding-task-${settings.dataGeneration}'),
                  onFinish: () => _finishFirstTask(settings.dataGeneration),
                  onCreate: (task) => ref
                      .read(onboardingCreationProvider)
                      .createTask(
                        task,
                        dataGeneration: settings.dataGeneration,
                      ),
                  taskExists: ref.read(onboardingCreationProvider).taskExists,
                  initialTaskCreated:
                      settings.onboardingTaskId != null &&
                      settings.onboardingTaskId == progress.taskId &&
                      progress.taskExists,
                ),
                OnboardingStage.notStarted ||
                OnboardingStage.welcome => OnboardingScreen(
                  key: ValueKey(
                    'onboarding-welcome-${settings.dataGeneration}',
                  ),
                  initialPage: settings.onboardingWelcomePage,
                  onPageChanged: (page) => unawaited(
                    _updateOnboardingProgress(
                      OnboardingStage.welcome,
                      welcomePage: page,
                      dataGeneration: settings.dataGeneration,
                    ),
                  ),
                  onSkip: () => unawaited(
                    _updateOnboardingProgress(
                      OnboardingStage.task,
                      dataGeneration: settings.dataGeneration,
                    ),
                  ),
                  onComplete: () => unawaited(
                    _updateOnboardingProgress(
                      OnboardingStage.task,
                      dataGeneration: settings.dataGeneration,
                    ),
                  ),
                ),
              },
            ),
      debugShowCheckedModeBanner: false,
    );
  }
}
