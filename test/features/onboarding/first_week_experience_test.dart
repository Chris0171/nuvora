import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/onboarding/domain/first_week_experience.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';

Task _task(
  String id,
  DateTime created, {
  bool completed = false,
  DateTime? due,
}) => Task(
  id: id,
  title: id,
  createdAt: created,
  dueDate: due,
  isCompleted: completed,
  priority: Priority.medium,
  repeatType: RepeatType.none,
);

Reminder _reminder(DateTime created) => Reminder(
  id: 'reminder',
  title: 'Reminder',
  createdAt: created,
  scheduledAt: created,
  isActive: true,
  type: ReminderType.task,
);

void main() {
  test(
    'counts seven local calendar dates and does not invent an earlier start',
    () {
      final start = DateTime.utc(2025, 3, 8);
      expect(FirstWeekExperience.dayNumber(null, start), isNull);
      expect(
        FirstWeekExperience.dayNumber(start, DateTime(2025, 3, 7)),
        isNull,
      );
      expect(FirstWeekExperience.dayNumber(start, DateTime(2025, 3, 8, 23)), 1);
      expect(FirstWeekExperience.dayNumber(start, DateTime(2025, 3, 14)), 7);
      expect(
        FirstWeekExperience.dayNumber(start, DateTime(2025, 3, 15)),
        isNull,
      );
    },
  );

  test(
    'counts only distinct days with recorded creations and ignores missing days',
    () {
      final start = DateTime(2025, 3, 8);
      final now = DateTime(2025, 3, 13, 12);
      final days = FirstWeekExperience.recordedCreationDays(
        start: start,
        now: now,
        tasks: [
          _task('old', DateTime(2025, 3, 7)),
          _task('one', DateTime(2025, 3, 8)),
          _task('same-day', DateTime(2025, 3, 8, 11)),
          _task('future', DateTime(2025, 3, 13, 13)),
        ],
        reminders: [_reminder(DateTime(2025, 3, 11))],
      );
      expect(days, 2);
      expect(FirstWeekExperience.dayNumber(start, now), 6);
    },
  );

  test('suggestions use real context, goals and persistent dismissals', () {
    final settings = UserSettings(
      userGoal: UserGoalSelection(goal: UserGoal.manageReminders),
    );
    expect(
      FirstWeekExperience.suggestion(
        settings: settings,
        day: 1,
        tasks: [],
        reminders: [],
      ),
      FirstWeekSuggestion.reminders,
    );
    final dismissed = settings.copyWith(
      dismissedFirstWeekSuggestions: FirstWeekSuggestion.reminders.bit,
    );
    expect(
      FirstWeekExperience.suggestion(
        settings: dismissed,
        day: 1,
        tasks: [],
        reminders: [],
      ),
      FirstWeekSuggestion.tasks,
    );
    final planningSettings = UserSettings(
      userGoal: UserGoalSelection(goal: UserGoal.organizeTasks),
      dismissedFirstWeekSuggestions: FirstWeekSuggestion.reminders.bit,
    );
    final pending = _task('pending', DateTime(2025, 3, 8));
    expect(
      FirstWeekExperience.suggestion(
        settings: planningSettings,
        day: 1,
        tasks: [pending],
        reminders: [],
      ),
      isNull,
    );
    expect(
      FirstWeekExperience.suggestion(
        settings: planningSettings,
        day: 2,
        tasks: [pending],
        reminders: [],
      ),
      FirstWeekSuggestion.planning,
    );
    final completed = _task('completed', DateTime(2025, 3, 8), completed: true);
    expect(
      FirstWeekExperience.suggestion(
        settings: planningSettings,
        day: 3,
        tasks: [completed],
        reminders: [],
      ),
      isNull,
    );
    expect(
      FirstWeekExperience.suggestion(
        settings: planningSettings,
        day: 4,
        tasks: [completed],
        reminders: [],
      ),
      FirstWeekSuggestion.insights,
    );
    expect(
      FirstWeekExperience.suggestion(
        settings: settings,
        day: 4,
        tasks: [pending, completed],
        reminders: [],
      ),
      FirstWeekSuggestion.insights,
    );
    final dated = _task(
      'dated',
      DateTime(2025, 3, 8),
      due: DateTime(2025, 3, 9),
    );
    expect(
      FirstWeekExperience.suggestion(
        settings: planningSettings,
        day: 4,
        tasks: [dated],
        reminders: [_reminder(DateTime(2025, 3, 8))],
      ),
      isNull,
    );
  });
}
