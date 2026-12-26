import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/domain/repositories/note_repository.dart';

class NoteController {
  NoteController({required this.repository});

  final NoteRepository repository;

  Future<List<Note>> loadNotes() async {
    return repository.getNotes();
  }

  Future<List<Note>> loadActiveNotes() async {
    return repository.getActiveNotes();
  }

  Future<List<Note>> loadArchivedNotes() async {
    return repository.getArchivedNotes();
  }

  Future<List<Note>> searchNotes(String query) async {
    return repository.searchNotes(query);
  }

  Future<List<Note>> searchAllNotes(String query) async {
    return repository.searchAllNotes(query);
  }

  Future<void> createNote(Note note) async {
    await repository.createNote(note);
  }

  Future<void> updateNote(Note note) async {
    await repository.updateNote(note);
  }

  Future<void> togglePin(Note note) async {
    await repository.updateNote(note.copyWith(isPinned: !note.isPinned));
  }

  Future<void> archiveNote(Note note) async {
    await repository.updateNote(note.copyWith(archived: true));
  }

  Future<void> unarchiveNote(Note note) async {
    await repository.updateNote(note.copyWith(archived: false));
  }

  Future<void> toggleArchive(Note note) async {
    await repository.updateNote(note.copyWith(archived: !note.archived));
  }

  Future<void> deleteNote(String noteId, {int dataGeneration = 0}) async {
    await repository.deleteNote(noteId, dataGeneration: dataGeneration);
  }
}
