import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/services/notification_service.dart';
import 'package:nuvora/services/permission_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize notification service
  try {
    await NotificationService().initialize();
  } catch (e) {
    // Log error but don't fail app startup
    AppLogger('main').warning('Failed to initialize NotificationService', e);
  }

  runApp(const ProviderScope(child: MyApp()));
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
  NotificationPermissionStatus? _lastPermission;
  bool _refreshPending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settingsSubscription = ref.listenManual(userSettingsProvider, (
      previous,
      next,
    ) {
      if (next.hasError) {
        const AppLogger(
          'main',
        ).error('Could not load user settings', next.error!, next.stackTrace);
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
          _lastPermission = status;
          _refreshPending = false;
          unawaited(_synchronizeReminders());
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

  Future<void> _synchronizeReminders() async {
    try {
      await ref
          .read(reminderNotificationSchedulerProvider)
          .synchronize(forceReschedule: true);
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not synchronize reminder notifications', error, stack);
    }
  }

  Future<void> _completeOnboarding() async {
    if (_savingOnboarding) return;
    _savingOnboarding = true;
    try {
      await ref.read(onboardingCreationProvider).finishOnboarding();
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not save onboarding state', error, stack);
      if (mounted) {
        _messengerKey.currentState?.showSnackBar(
          const SnackBar(
            content: Text('Could not save progress. Please try again.'),
          ),
        );
      }
    } finally {
      _savingOnboarding = false;
    }
  }

  Future<void> _finishFirstTask() async {
    try {
      await ref.read(onboardingCreationProvider).finishTaskStep();
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not save onboarding progress', error, stack);
      if (mounted) {
        _messengerKey.currentState?.showSnackBar(
          const SnackBar(
            content: Text('Could not save progress. Please try again.'),
          ),
        );
      }
    }
  }

  Future<void> _returnToFirstTask() async {
    try {
      await ref.read(userSettingsProvider.notifier).returnToOnboardingTask();
      if (mounted) ref.invalidate(onboardingRecoveryProvider);
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not save onboarding progress', error, stack);
      if (mounted) {
        _messengerKey.currentState?.showSnackBar(
          const SnackBar(
            content: Text('Could not save progress. Please try again.'),
          ),
        );
      }
    }
  }

  Future<void> _updateOnboardingProgress(
    OnboardingStage stage, {
    int? welcomePage,
  }) async {
    try {
      await ref
          .read(userSettingsProvider.notifier)
          .updateOnboardingProgress(stage: stage, welcomePage: welcomePage);
    } catch (error, stack) {
      const AppLogger(
        'main',
      ).error('Could not save onboarding progress', error, stack);
      if (mounted) {
        _messengerKey.currentState?.showSnackBar(
          const SnackBar(
            content: Text('Could not save progress. Please try again.'),
          ),
        );
      }
    }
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
    _permissionSubscription.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      theme: buildAppTheme(seedColor: seedColor),
      darkTheme: buildDarkAppTheme(seedColor: seedColor),
      themeMode: themeMode,
      scaffoldMessengerKey: _messengerKey,
      home: settings == null
          ? settingsAsync.hasError
                ? Scaffold(
                    body: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Could not load settings.'),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(userSettingsProvider),
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  )
                : const Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Loading settings',
                      ),
                    ),
                  )
          : settings.hasCompletedOnboarding
          ? const AppShell()
          : recovery!.when(
              loading: () => const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stack) => Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Could not recover onboarding.'),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(onboardingRecoveryProvider),
                        child: const Text('Try again'),
                      ),
                    ],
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
                  onFinish: _completeOnboarding,
                  onBack: _returnToFirstTask,
                  onCreate: ref.read(onboardingCreationProvider).createReminder,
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
                  onFinish: _finishFirstTask,
                  onCreate: ref.read(onboardingCreationProvider).createTask,
                  taskExists: ref.read(onboardingCreationProvider).taskExists,
                  initialTaskCreated:
                      settings.onboardingTaskId != null &&
                      settings.onboardingTaskId == progress.taskId &&
                      progress.taskExists,
                ),
                OnboardingStage.notStarted ||
                OnboardingStage.welcome => OnboardingScreen(
                  initialPage: settings.onboardingWelcomePage,
                  onPageChanged: (page) => unawaited(
                    _updateOnboardingProgress(
                      OnboardingStage.welcome,
                      welcomePage: page,
                    ),
                  ),
                  onSkip: () => unawaited(
                    _updateOnboardingProgress(OnboardingStage.task),
                  ),
                  onComplete: () => unawaited(
                    _updateOnboardingProgress(OnboardingStage.task),
                  ),
                ),
              },
            ),
      debugShowCheckedModeBanner: false,
    );
  }
}
