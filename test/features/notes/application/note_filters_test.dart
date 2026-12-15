import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/notes/application/note_filters.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';

Note _note({
  String id = 'note',
  bool pinned = false,
  bool archived = false,
  DateTime? createdAt,
  DateTime? updatedAt,
  DateTime? deletedAt,
}) {
  final created = createdAt ?? DateTime(2025, 1, 1);
  return Note(
    id: id,
    title: id,
    content: 'content',
    createdAt: created,
    updatedAt: updatedAt ?? created,
    isPinned: pinned,
    archived: archived,
    deletedAt: deletedAt,
  );
}

void main() {
  group('NoteFilters', () {
    test('default view includes active notes and excludes archived/deleted', () {
      final notes = [
        _note(id: 'active'),
        _note(id: 'archived', archived: true),
        _note(id: 'deleted', deletedAt: DateTime(2026, 1, 1)),
      ];

      expect(
        const NoteFilters().applyTo(notes).map((note) => note.id),
        ['active'],
      );
      expect(const NoteFilters().hasActiveFilters, isFalse);
      expect(const NoteFilters().activeFilterCount, 0);
    });

    test('filters pinned and unpinned notes', () {
      final notes = [
        _note(id: 'pinned', pinned: true),
        _note(id: 'unpinned'),
      ];

      expect(
        const NoteFilters(pinned: NotePinnedFilter.pinned)
            .applyTo(notes)
            .map((note) => note.id),
        ['pinned'],
      );
      expect(
        const NoteFilters(pinned: NotePinnedFilter.unpinned)
            .applyTo(notes)
            .map((note) => note.id),
        ['unpinned'],
      );
    });

    test('filters active, archived, and all archive states', () {
      final notes = [
        _note(id: 'active'),
        _note(id: 'archived', archived: true),
      ];

      expect(
        const NoteFilters(archive: NoteArchiveFilter.active)
            .applyTo(notes)
            .map((note) => note.id),
        ['active'],
      );
      expect(
        const NoteFilters(archive: NoteArchiveFilter.archived)
            .applyTo(notes)
            .map((note) => note.id),
        ['archived'],
      );
      expect(
        const NoteFilters(archive: NoteArchiveFilter.all)
            .applyTo(notes)
            .map((note) => note.id),
        ['active', 'archived'],
      );
    });

    test('filters using updatedAt and local day boundaries', () {
      final now = DateTime(2026, 1, 1, 23, 59);
      final notes = [
        _note(
          id: 'updated-today',
          createdAt: DateTime(2024, 1, 1),
          updatedAt: DateTime(2026, 1, 1, 23, 59),
        ),
        _note(id: 'yesterday', updatedAt: DateTime(2025, 12, 31, 23, 59)),
        _note(id: 'future', updatedAt: DateTime(2026, 1, 2)),
      ];

      expect(
        NoteFilters(date: NoteDateFilter.today)
            .applyTo(notes, now: now)
            .map((note) => note.id),
        ['updated-today'],
      );
    });

    test('last 7 and 30 days include the exact first day and exclude older', () {
      final now = DateTime(2026, 1, 1, 12);
      final notes = [
        _note(id: 'seven-start', updatedAt: DateTime(2025, 12, 26)),
        _note(id: 'seven-outside', updatedAt: DateTime(2025, 12, 25)),
        _note(id: 'thirty-start', updatedAt: DateTime(2025, 12, 3)),
        _note(id: 'thirty-outside', updatedAt: DateTime(2025, 12, 2)),
        _note(id: 'today', updatedAt: DateTime(2026, 1, 1, 23, 59)),
      ];

      expect(
        NoteFilters(date: NoteDateFilter.last7Days)
            .applyTo(notes, now: now)
            .map((note) => note.id),
        ['seven-start', 'today'],
      );
      expect(
        NoteFilters(date: NoteDateFilter.last30Days)
            .applyTo(notes, now: now)
            .map((note) => note.id),
        ['seven-start', 'seven-outside', 'thirty-start', 'today'],
      );
    });

    test('this month uses both year and month', () {
      final notes = [
        _note(id: 'start', updatedAt: DateTime(2026, 1, 1)),
        _note(id: 'end', updatedAt: DateTime(2026, 1, 31, 23, 59)),
        _note(id: 'previous-year', updatedAt: DateTime(2025, 1, 31)),
        _note(id: 'previous-month', updatedAt: DateTime(2025, 12, 31)),
      ];

      expect(
        NoteFilters(date: NoteDateFilter.thisMonth)
            .applyTo(notes, now: DateTime(2026, 1, 1))
            .map((note) => note.id),
        ['start', 'end'],
      );
    });

    test('custom range includes both local date endpoints', () {
      final notes = [
        _note(id: 'before', updatedAt: DateTime(2025, 12, 31, 23, 59)),
        _note(id: 'start', updatedAt: DateTime(2026, 1, 1, 12)),
        _note(id: 'end', updatedAt: DateTime(2026, 1, 3, 23, 59)),
        _note(id: 'after', updatedAt: DateTime(2026, 1, 4)),
      ];

      expect(
        NoteFilters(
          date: NoteDateFilter.custom,
          customStartDate: DateTime(2026, 1, 1, 16),
          customEndDate: DateTime(2026, 1, 3, 2),
        ).applyTo(notes).map((note) => note.id),
        ['start', 'end'],
      );
    });

    test('combines pinned, archive, and date criteria', () {
      final now = DateTime(2026, 6, 15, 20);
      final notes = [
        _note(
          id: 'match',
          pinned: true,
          updatedAt: DateTime(2026, 6, 15),
        ),
        _note(
          id: 'not-pinned',
          updatedAt: DateTime(2026, 6, 15),
        ),
        _note(
          id: 'archived',
          pinned: true,
          archived: true,
          updatedAt: DateTime(2026, 6, 15),
        ),
        _note(
          id: 'old',
          pinned: true,
          updatedAt: DateTime(2026, 6, 7),
        ),
      ];

      expect(
        NoteFilters(
          pinned: NotePinnedFilter.pinned,
          archive: NoteArchiveFilter.active,
          date: NoteDateFilter.last7Days,
        ).applyTo(notes, now: now).map((note) => note.id),
        ['match'],
      );
    });
  });
}
