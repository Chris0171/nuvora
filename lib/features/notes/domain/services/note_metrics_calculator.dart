import 'package:nuvora/features/notes/domain/entities/note.dart';

class NoteMetricsCalculator {
  const NoteMetricsCalculator();

  int getRecentNotesCount(
    List<Note> notes, {
    required DateTime now,
    int days = 7,
  }) {
    final threshold = now.subtract(Duration(days: days));
    return notes.where((note) => note.createdAt.isAfter(threshold)).length;
  }
}
