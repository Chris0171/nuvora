import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/domain/repositories/note_repository.dart';

class EmptyNoteRepository extends Fake implements NoteRepository {
  @override
  Future<List<Note>> getNotes() async => [];

  @override
  Future<List<Note>> getActiveNotes() async => [];

  @override
  Future<List<Note>> getArchivedNotes() async => [];
}
