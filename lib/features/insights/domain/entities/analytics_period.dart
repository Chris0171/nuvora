enum AnalyticsPeriodType { day, week, month, year }

class AnalyticsPeriod {
  AnalyticsPeriod._({
    required this.type,
    required this.anchorDate,
    required this.startDate,
    required this.endDate,
  });

  factory AnalyticsPeriod({
    required AnalyticsPeriodType type,
    required DateTime anchor,
  }) {
    final localAnchor = anchor.toLocal();
    final anchorDate = DateTime(
      localAnchor.year,
      localAnchor.month,
      localAnchor.day,
    );
    final startDate = switch (type) {
      AnalyticsPeriodType.day => anchorDate,
      AnalyticsPeriodType.week => DateTime(
        anchorDate.year,
        anchorDate.month,
        anchorDate.day - anchorDate.weekday + 1,
      ),
      AnalyticsPeriodType.month => DateTime(anchorDate.year, anchorDate.month),
      AnalyticsPeriodType.year => DateTime(anchorDate.year),
    };
    final endDate = switch (type) {
      AnalyticsPeriodType.day => startDate,
      AnalyticsPeriodType.week => DateTime(
        startDate.year,
        startDate.month,
        startDate.day + 6,
      ),
      AnalyticsPeriodType.month => DateTime(
        startDate.year,
        startDate.month + 1,
        0,
      ),
      AnalyticsPeriodType.year => DateTime(startDate.year, 12, 31),
    };

    return AnalyticsPeriod._(
      type: type,
      anchorDate: anchorDate,
      startDate: startDate,
      endDate: endDate,
    );
  }

  final AnalyticsPeriodType type;
  final DateTime anchorDate;
  final DateTime startDate;
  final DateTime endDate;

  String get startDateKey => dateKeyFor(startDate);
  String get endDateKey => dateKeyFor(endDate);

  int get expectedSnapshotCount => _calendarDaysBetween(startDate, endDate) + 1;

  bool canNavigateForward({DateTime? today}) {
    final current = AnalyticsPeriod(
      type: type,
      anchor: today ?? DateTime.now(),
    );
    return startDate.isBefore(current.startDate);
  }

  bool isCurrentPeriod({DateTime? today}) {
    final current = AnalyticsPeriod(
      type: type,
      anchor: today ?? DateTime.now(),
    );
    return startDate == current.startDate;
  }

  AnalyticsPeriod shift(int amount, {DateTime? today}) {
    if (amount == 0) return this;

    final nextAnchor = switch (type) {
      AnalyticsPeriodType.day => DateTime(
        anchorDate.year,
        anchorDate.month,
        anchorDate.day + amount,
      ),
      AnalyticsPeriodType.week => DateTime(
        startDate.year,
        startDate.month,
        startDate.day + (amount * 7),
      ),
      AnalyticsPeriodType.month => DateTime(
        startDate.year,
        startDate.month + amount,
      ),
      AnalyticsPeriodType.year => DateTime(startDate.year + amount),
    };
    final candidate = AnalyticsPeriod(type: type, anchor: nextAnchor);
    final current = AnalyticsPeriod(
      type: type,
      anchor: today ?? DateTime.now(),
    );
    if (amount > 0 && candidate.startDate.isAfter(current.startDate)) {
      return current;
    }
    return candidate;
  }

  static String dateKeyFor(DateTime timestamp) {
    final localDate = timestamp.toLocal();
    return '${localDate.year.toString().padLeft(4, '0')}-'
        '${localDate.month.toString().padLeft(2, '0')}-'
        '${localDate.day.toString().padLeft(2, '0')}';
  }

  static int _calendarDaysBetween(DateTime start, DateTime end) {
    final utcStart = DateTime.utc(start.year, start.month, start.day);
    final utcEnd = DateTime.utc(end.year, end.month, end.day);
    return utcEnd.difference(utcStart).inDays;
  }
}
