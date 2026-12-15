import 'package:nuvora/features/notes/domain/entities/note.dart';

enum NotePinnedFilter { all, pinned, unpinned }

enum NoteArchiveFilter { all, active, archived }

enum NoteDateFilter { any, today, last7Days, last30Days, thisMonth, custom }

class NoteFilters {
  const NoteFilters({
    this.pinned = NotePinnedFilter.all,
    this.archive = NoteArchiveFilter.active,
    this.date = NoteDateFilter.any,
    this.customStartDate,
    this.customEndDate,
  }) : assert((customStartDate == null) == (customEndDate == null));

  final NotePinnedFilter pinned;
  final NoteArchiveFilter archive;
  final NoteDateFilter date;
  final DateTime? customStartDate;
  final DateTime? customEndDate;

  bool get hasActiveFilters =>
      pinned != NotePinnedFilter.all ||
      archive == NoteArchiveFilter.archived ||
      date != NoteDateFilter.any;

  int get activeFilterCount =>
      (pinned == NotePinnedFilter.all ? 0 : 1) +
      (archive == NoteArchiveFilter.archived ? 1 : 0) +
      (date == NoteDateFilter.any ? 0 : 1);

  NoteFilters copyWith({NoteArchiveFilter? archive}) {
    return NoteFilters(
      pinned: pinned,
      archive: archive ?? this.archive,
      date: date,
      customStartDate: customStartDate,
      customEndDate: customEndDate,
    );
  }

  List<Note> applyTo(Iterable<Note> notes, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    return notes.where((note) {
      if (note.deletedAt != null) return false;
      if (pinned == NotePinnedFilter.pinned && !note.isPinned) return false;
      if (pinned == NotePinnedFilter.unpinned && note.isPinned) return false;
      if (archive == NoteArchiveFilter.active && note.archived) return false;
      if (archive == NoteArchiveFilter.archived && !note.archived) return false;
      return _matchesDate(note, today);
    }).toList(growable: false);
  }

  bool _matchesDate(Note note, DateTime today) {
    if (date == NoteDateFilter.any) return true;

    final updatedDay = _dateOnly(note.updatedAt);
    switch (date) {
      case NoteDateFilter.any:
        return true;
      case NoteDateFilter.today:
        return updatedDay == today;
      case NoteDateFilter.last7Days:
        return _isWithinRecentDays(updatedDay, today, 7);
      case NoteDateFilter.last30Days:
        return _isWithinRecentDays(updatedDay, today, 30);
      case NoteDateFilter.thisMonth:
        return updatedDay.year == today.year && updatedDay.month == today.month;
      case NoteDateFilter.custom:
        final start = customStartDate;
        final end = customEndDate;
        return start != null &&
            end != null &&
            !end.isBefore(start) &&
            !updatedDay.isBefore(_dateOnly(start)) &&
            !updatedDay.isAfter(_dateOnly(end));
    }
  }

  bool _isWithinRecentDays(DateTime updatedDay, DateTime today, int days) {
    final start = today.subtract(Duration(days: days - 1));
    return !updatedDay.isBefore(start) && !updatedDay.isAfter(today);
  }

  DateTime _dateOnly(DateTime date) {
    final localDate = date.toLocal();
    return DateTime(localDate.year, localDate.month, localDate.day);
  }
}
