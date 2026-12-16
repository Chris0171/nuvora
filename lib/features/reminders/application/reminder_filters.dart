import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';

enum ReminderStatusFilter { all, active, inactive }

enum ReminderDateFilter {
  any,
  today,
  tomorrow,
  thisWeek,
  next7Days,
  thisMonth,
  overdue,
  custom,
}

class ReminderFilters {
  const ReminderFilters({
    this.status = ReminderStatusFilter.all,
    this.date = ReminderDateFilter.any,
    this.type,
    this.customStartDate,
    this.customEndDate,
  }) : assert((customStartDate == null) == (customEndDate == null));

  final ReminderStatusFilter status;
  final ReminderDateFilter date;
  final ReminderType? type;
  final DateTime? customStartDate;
  final DateTime? customEndDate;

  bool get hasActiveFilters =>
      status != ReminderStatusFilter.all ||
      date != ReminderDateFilter.any ||
      type != null;

  int get activeFilterCount =>
      (status == ReminderStatusFilter.all ? 0 : 1) +
      (date == ReminderDateFilter.any ? 0 : 1) +
      (type == null ? 0 : 1);

  List<Reminder> applyTo(Iterable<Reminder> reminders, {DateTime? now}) {
    final currentTime = (now ?? DateTime.now()).toLocal();
    final today = _dateOnly(currentTime);

    return reminders
        .where((reminder) {
          if (reminder.deletedAt != null) return false;
          if (status == ReminderStatusFilter.active && !reminder.isActive) {
            return false;
          }
          if (status == ReminderStatusFilter.inactive && reminder.isActive) {
            return false;
          }
          if (type != null && reminder.type != type) return false;
          return _matchesDate(reminder.scheduledAt, today, currentTime);
        })
        .toList(growable: false);
  }

  bool _matchesDate(DateTime scheduledAt, DateTime today, DateTime now) {
    if (date == ReminderDateFilter.any) return true;

    final localScheduledAt = scheduledAt.toLocal();
    final scheduledDay = _dateOnly(localScheduledAt);
    switch (date) {
      case ReminderDateFilter.any:
        return true;
      case ReminderDateFilter.today:
        return scheduledDay == today;
      case ReminderDateFilter.tomorrow:
        return scheduledDay == today.add(const Duration(days: 1));
      case ReminderDateFilter.thisWeek:
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        final nextWeekStart = weekStart.add(const Duration(days: 7));
        return !scheduledDay.isBefore(weekStart) &&
            scheduledDay.isBefore(nextWeekStart);
      case ReminderDateFilter.next7Days:
        final end = DateTime(today.year, today.month, today.day + 7);
        return !localScheduledAt.isBefore(now) &&
            localScheduledAt.isBefore(end);
      case ReminderDateFilter.thisMonth:
        return scheduledDay.year == today.year &&
            scheduledDay.month == today.month;
      case ReminderDateFilter.overdue:
        return localScheduledAt.isBefore(now);
      case ReminderDateFilter.custom:
        final start = customStartDate;
        final end = customEndDate;
        if (start == null || end == null || end.isBefore(start)) return false;
        final startDay = _dateOnly(start);
        final endDay = _dateOnly(end);
        final endExclusive = DateTime(
          endDay.year,
          endDay.month,
          endDay.day + 1,
        );
        return !localScheduledAt.isBefore(startDay) &&
            localScheduledAt.isBefore(endExclusive);
    }
  }

  DateTime _dateOnly(DateTime date) {
    final localDate = date.toLocal();
    return DateTime(localDate.year, localDate.month, localDate.day);
  }
}
