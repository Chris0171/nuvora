import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';

void main() {
  test('optional goal preserves and clears correctly', () {
    final goal = UserGoalSelection(goal: UserGoal.organizeTasks);
    final settings = UserSettings(userGoal: goal);
    expect(const UserSettings().userGoal, isNull);
    expect(settings.copyWith(language: 'es').userGoal, goal);
    expect(settings.copyWith(clearUserGoal: true).userGoal, isNull);
  });

  test('custom descriptions are optional, trimmed and validated', () {
    expect(
      UserGoalSelection(
        goal: UserGoal.other,
        customDescription: '  ',
      ).customDescription,
      isNull,
    );
    expect(
      UserGoalSelection(
        goal: UserGoal.other,
        customDescription: '  Plan  ',
      ).customDescription,
      'Plan',
    );
    expect(
      () => UserGoalSelection(
        goal: UserGoal.organizeTasks,
        customDescription: 'Not allowed',
      ),
      throwsArgumentError,
    );
    expect(
      () => UserGoalSelection(
        goal: UserGoal.other,
        customDescription: 'a' * (UserGoalSelection.maxDescriptionLength + 1),
      ),
      throwsArgumentError,
    );
    expect(
      UserGoalSelection(
        goal: UserGoal.other,
        customDescription: '😀' * 120,
      ).customDescription?.runes.length,
      120,
    );
  });
}
