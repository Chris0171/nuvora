import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/features/reminders/application/reminder_filters.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';

Reminder _reminder(
  String id,
  DateTime scheduledAt, {
  bool isActive = true,
  ReminderType type = ReminderType.task,
  bool archived = false,
  DateTime? deletedAt,
}) {
  return Reminder(
    id: id,
    title: id,
    scheduledAt: scheduledAt,
    type: type,
    isActive: isActive,
    createdAt: DateTime(2025, 1, 1),
    archived: archived,
    deletedAt: deletedAt,
  );
}

void main() {
  final now = DateTime(2026, 1, 31, 12);
  final reminders = [
    _reminder('past-today', DateTime(2026, 1, 31, 9)),
    _reminder('future-today', DateTime(2026, 1, 31, 13)),
    _reminder(
      'tomorrow-note',
      DateTime(2026, 2, 1, 10),
      isActive: false,
      type: ReminderType.note,
    ),
    _reminder('next-week', DateTime(2026, 2, 2, 9)),
    _reminder('next-seven-end', DateTime(2026, 2, 7)),
    _reminder('last-month', DateTime(2025, 12, 31, 23, 59)),
    _reminder(
      'archived-inactive',
      DateTime(2026, 1, 31, 14),
      isActive: false,
      archived: true,
    ),
    _reminder(
      'deleted',
      DateTime(2026, 1, 31, 14),
      deletedAt: DateTime(2026, 1, 30),
    ),
  ];

  group('ReminderFilters', () {
    test('no filters preserve active and inactive non-deleted reminders', () {
      expect(
        const ReminderFilters()
            .applyTo(reminders, now: now)
            .map((reminder) => reminder.id),
        [
          'past-today',
          'future-today',
          'tomorrow-note',
          'next-week',
          'next-seven-end',
          'last-month',
          'archived-inactive',
        ],
      );
    });

    test(
      'filters active and inactive status without conflating archive state',
      () {
        expect(
          const ReminderFilters(
            status: ReminderStatusFilter.active,
          ).applyTo(reminders, now: now).map((reminder) => reminder.id),
          [
            'past-today',
            'future-today',
            'next-week',
            'next-seven-end',
            'last-month',
          ],
        );
        expect(
          const ReminderFilters(
            status: ReminderStatusFilter.inactive,
          ).applyTo(reminders, now: now).map((reminder) => reminder.id),
          ['tomorrow-note', 'archived-inactive'],
        );
      },
    );

    test('filters by every current ReminderType', () {
      expect(
        ReminderType.values,
        containsAll([ReminderType.task, ReminderType.note]),
      );
      expect(
        const ReminderFilters(
          type: ReminderType.note,
        ).applyTo(reminders, now: now).map((reminder) => reminder.id),
        ['tomorrow-note'],
      );
    });

    test(
      'today includes earlier and later scheduled times on the local day',
      () {
        expect(
          const ReminderFilters(
            date: ReminderDateFilter.today,
          ).applyTo(reminders, now: now).map((reminder) => reminder.id),
          ['past-today', 'future-today', 'archived-inactive'],
        );
      },
    );

    test('tomorrow and this week use calendar-day boundaries', () {
      expect(
        const ReminderFilters(
          date: ReminderDateFilter.tomorrow,
        ).applyTo(reminders, now: now).map((reminder) => reminder.id),
        ['tomorrow-note'],
      );
      expect(
        const ReminderFilters(
          date: ReminderDateFilter.thisWeek,
        ).applyTo(reminders, now: now).map((reminder) => reminder.id),
        ['past-today', 'future-today', 'tomorrow-note', 'archived-inactive'],
      );
    });

    test(
      'next seven days are future local dates and exclude the end boundary',
      () {
        expect(
          const ReminderFilters(
            date: ReminderDateFilter.next7Days,
          ).applyTo(reminders, now: now).map((reminder) => reminder.id),
          ['future-today', 'tomorrow-note', 'next-week', 'archived-inactive'],
        );
      },
    );

    test('this month uses both month and year', () {
      expect(
        const ReminderFilters(
          date: ReminderDateFilter.thisMonth,
        ).applyTo(reminders, now: now).map((reminder) => reminder.id),
        ['past-today', 'future-today', 'archived-inactive'],
      );
    });

    test('past due compares the scheduled instant against now', () {
      expect(
        const ReminderFilters(
          date: ReminderDateFilter.overdue,
        ).applyTo(reminders, now: now).map((reminder) => reminder.id),
        ['past-today', 'last-month'],
      );
    });

    test(
      'custom range includes both local date boundaries across year change',
      () {
        expect(
          ReminderFilters(
            date: ReminderDateFilter.custom,
            customStartDate: DateTime(2025, 12, 31),
            customEndDate: DateTime(2026, 1, 31),
          ).applyTo(reminders, now: now).map((reminder) => reminder.id),
          ['past-today', 'future-today', 'last-month', 'archived-inactive'],
        );
      },
    );

    test('combines status, date, and type without mutating source data', () {
      final result = ReminderFilters(
        status: ReminderStatusFilter.inactive,
        date: ReminderDateFilter.next7Days,
        type: ReminderType.note,
      ).applyTo(reminders, now: now);

      expect(result.map((reminder) => reminder.id), ['tomorrow-note']);
      expect(reminders, hasLength(8));
    });

    test('reports active filter count and supports clearing all criteria', () {
      const filters = ReminderFilters(
        status: ReminderStatusFilter.active,
        date: ReminderDateFilter.today,
        type: ReminderType.task,
      );

      expect(filters.hasActiveFilters, isTrue);
      expect(filters.activeFilterCount, 3);
      expect(const ReminderFilters().hasActiveFilters, isFalse);
    });
  });
}
