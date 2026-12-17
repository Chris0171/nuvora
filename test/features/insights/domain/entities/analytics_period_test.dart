import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/insights/domain/entities/analytics_period.dart';

void main() {
  test('uses the selected local day as inclusive day bounds', () {
    final period = AnalyticsPeriod(
      type: AnalyticsPeriodType.day,
      anchor: DateTime(2026, 6, 16, 23, 45),
    );

    expect(period.startDateKey, '2026-06-16');
    expect(period.endDateKey, '2026-06-16');
    expect(period.expectedSnapshotCount, 1);
  });

  test('uses Monday through Sunday across month and year boundaries', () {
    final period = AnalyticsPeriod(
      type: AnalyticsPeriodType.week,
      anchor: DateTime(2026, 1, 1),
    );

    expect(period.startDateKey, '2025-12-29');
    expect(period.endDateKey, '2026-01-04');
    expect(period.expectedSnapshotCount, 7);
  });

  test('calculates month lengths including leap February', () {
    final months = {
      DateTime(2025, 2): 28,
      DateTime(2024, 2): 29,
      DateTime(2026, 4): 30,
      DateTime(2026, 1): 31,
    };

    for (final entry in months.entries) {
      final period = AnalyticsPeriod(
        type: AnalyticsPeriodType.month,
        anchor: entry.key,
      );
      expect(period.endDate.day, entry.value);
      expect(period.expectedSnapshotCount, entry.value);
    }
  });

  test(
    'calculates calendar year length and navigates over year boundaries',
    () {
      final leapYear = AnalyticsPeriod(
        type: AnalyticsPeriodType.year,
        anchor: DateTime(2024, 6, 20),
      );
      final yearEnd = AnalyticsPeriod(
        type: AnalyticsPeriodType.year,
        anchor: DateTime(2025, 12, 31),
      );

      expect(leapYear.expectedSnapshotCount, 366);
      expect(
        yearEnd.shift(1, today: DateTime(2026, 4, 1)).startDateKey,
        '2026-01-01',
      );
      expect(
        yearEnd.shift(1, today: DateTime(2025, 7, 1)).startDateKey,
        '2025-01-01',
      );
    },
  );

  test('navigates periods without selecting a future period', () {
    final currentWeek = AnalyticsPeriod(
      type: AnalyticsPeriodType.week,
      anchor: DateTime(2026, 6, 17),
    );
    final previousWeek = currentWeek.shift(-1, today: DateTime(2026, 6, 17));

    expect(previousWeek.startDateKey, '2026-06-08');
    expect(
      previousWeek.canNavigateForward(today: DateTime(2026, 6, 17)),
      isTrue,
    );
    expect(
      previousWeek.shift(1, today: DateTime(2026, 6, 17)).startDateKey,
      currentWeek.startDateKey,
    );
    expect(
      currentWeek.canNavigateForward(today: DateTime(2026, 6, 17)),
      isFalse,
    );
    expect(
      currentWeek.shift(1, today: DateTime(2026, 6, 17)).startDateKey,
      currentWeek.startDateKey,
    );
  });
}
