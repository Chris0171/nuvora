import 'package:nuvora/features/settings/domain/entities/user_goal.dart';

enum ThemePreference { system, light, dark }

enum OnboardingStage { notStarted, welcome, task, taskReview, reminder }

String firstWeekDateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

enum FirstWeekSuggestion {
  tasks(1),
  reminders(2),
  planning(4),
  insights(8);

  const FirstWeekSuggestion(this.bit);
  final int bit;
}

enum AccentColorPreference {
  blue(0xFF3B82F6),
  indigo(0xFF6366F1),
  teal(0xFF0F766E),
  violet(0xFF8B5CF6),
  rose(0xFFE11D48);

  const AccentColorPreference(this.seedColorValue);

  final int seedColorValue;
}

class UserSettings {
  const UserSettings({
    this.themePreference = ThemePreference.system,
    this.accentColor = AccentColorPreference.blue,
    this.notificationsEnabled = true,
    this.language = 'en',
    this.hasCompletedOnboarding = false,
    this.userGoal,
    this.firstWeekStartDate,
    this.dismissedFirstWeekSuggestions = 0,
    this.onboardingStage = OnboardingStage.notStarted,
    this.onboardingWelcomePage = 0,
    this.onboardingTaskId,
    this.onboardingReminderId,
    this.dataGeneration = 0,
  });

  final ThemePreference themePreference;
  final AccentColorPreference accentColor;
  final bool notificationsEnabled;
  final String language;
  final bool hasCompletedOnboarding;
  final UserGoalSelection? userGoal;
  // Calendar date, not an instant; persisted values use UTC date components.
  final DateTime? firstWeekStartDate;
  final int dismissedFirstWeekSuggestions;
  final OnboardingStage onboardingStage;
  final int onboardingWelcomePage;
  final String? onboardingTaskId;
  final String? onboardingReminderId;
  final int dataGeneration;

  bool hasDismissedFirstWeekSuggestion(FirstWeekSuggestion suggestion) =>
      dismissedFirstWeekSuggestions & suggestion.bit != 0;

  UserSettings copyWith({
    ThemePreference? themePreference,
    AccentColorPreference? accentColor,
    bool? notificationsEnabled,
    String? language,
    bool? hasCompletedOnboarding,
    UserGoalSelection? userGoal,
    bool clearUserGoal = false,
    DateTime? firstWeekStartDate,
    int? dismissedFirstWeekSuggestions,
    OnboardingStage? onboardingStage,
    int? onboardingWelcomePage,
    String? onboardingTaskId,
    String? onboardingReminderId,
    bool clearOnboardingTaskId = false,
    bool clearOnboardingReminderId = false,
    int? dataGeneration,
  }) {
    return UserSettings(
      themePreference: themePreference ?? this.themePreference,
      accentColor: accentColor ?? this.accentColor,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      language: language ?? this.language,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      userGoal: clearUserGoal ? null : userGoal ?? this.userGoal,
      firstWeekStartDate: firstWeekStartDate ?? this.firstWeekStartDate,
      dismissedFirstWeekSuggestions:
          dismissedFirstWeekSuggestions ?? this.dismissedFirstWeekSuggestions,
      onboardingStage: onboardingStage ?? this.onboardingStage,
      onboardingWelcomePage:
          onboardingWelcomePage ?? this.onboardingWelcomePage,
      onboardingTaskId: clearOnboardingTaskId
          ? null
          : onboardingTaskId ?? this.onboardingTaskId,
      onboardingReminderId: clearOnboardingReminderId
          ? null
          : onboardingReminderId ?? this.onboardingReminderId,
      dataGeneration: dataGeneration ?? this.dataGeneration,
    );
  }
}
