enum UserGoal {
  organizeTasks,
  improveProductivity,
  buildOrganizationHabits,
  manageReminders,
  organizeWorkOrStudy,
  overviewActivities,
  other,
}

class UserGoalSelection {
  factory UserGoalSelection({
    required UserGoal goal,
    String? customDescription,
  }) {
    final trimmed = customDescription?.trim();
    final description = trimmed == null || trimmed.isEmpty ? null : trimmed;
    if (description != null && goal != UserGoal.other) {
      throw ArgumentError('A custom description requires the other goal.');
    }
    if (description != null &&
        description.runes.length > maxDescriptionLength) {
      throw ArgumentError('Goal description is too long.');
    }
    return UserGoalSelection._(goal, description);
  }

  const UserGoalSelection._(this.goal, this.customDescription);

  static const maxDescriptionLength = 120;
  final UserGoal goal;
  final String? customDescription;

  @override
  bool operator ==(Object other) =>
      other is UserGoalSelection &&
      goal == other.goal &&
      customDescription == other.customDescription;

  @override
  int get hashCode => Object.hash(goal, customDescription);
}
