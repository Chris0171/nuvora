import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class CreateNoteScreen extends ConsumerStatefulWidget {
  const CreateNoteScreen({super.key, this.initialNote});

  final Note? initialNote;

  @override
  ConsumerState<CreateNoteScreen> createState() => _CreateNoteScreenState();
}

class _CreateNoteScreenState extends ConsumerState<CreateNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late bool _isPinned;
  late bool _isArchived;
  bool _isSaving = false;

  bool get _isEdit => widget.initialNote != null;

  @override
  void initState() {
    super.initState();
    _isPinned = widget.initialNote?.isPinned ?? false;
    _isArchived = widget.initialNote?.archived ?? false;
    _titleController = TextEditingController(text: widget.initialNote?.title);
    _contentController = TextEditingController(
      text: widget.initialNote?.content,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) {
      return;
    }

    setState(() => _isSaving = true);
    if (!_isEdit) {
      HapticFeedback.lightImpact();
    }

    final DateTime now = DateTime.now();
    final Note note =
        (widget.initialNote ??
                Note(
                  id: DateTime.now().microsecondsSinceEpoch.toString(),
                  title: '',
                  content: '',
                  createdAt: now,
                  isPinned: _isPinned,
                  archived: _isArchived,
                ))
            .copyWith(
              title: _titleController.text.trim(),
              content: _contentController.text.trim(),
              isPinned: _isPinned,
              archived: _isArchived,
              updatedAt: now,
            );

    try {
      if (_isEdit) {
        await ref.read(noteControllerProvider).updateNote(note);
      } else {
        await ref.read(noteControllerProvider).createNote(note);
      }
      ref.invalidate(notesProvider);
      ref.invalidate(activeNotesProvider);
      ref.invalidate(unfilteredActiveNotesProvider);
      ref.invalidate(archivedNotesProvider);
      ref.invalidate(allNotesProvider);
      if (mounted) Navigator.of(context).pop(true);
    } on StaleDataException {
      ref.invalidate(notesProvider);
      ref.invalidate(activeNotesProvider);
      ref.invalidate(unfilteredActiveNotesProvider);
      ref.invalidate(archivedNotesProvider);
      ref.invalidate(allNotesProvider);
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.notesStale,
        );
        Navigator.of(context).pop(false);
      }
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          _isEdit
              ? AppLocalizations.of(context)!.notesUpdateError
              : AppLocalizations.of(context)!.notesSaveError,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? strings.notesEdit : strings.notesNew),
        titleTextStyle: AppTypography.headlineLarge,
        actions: [
          if (_isEdit)
            IconButton(
              icon: Icon(
                _isArchived ? Icons.unarchive_outlined : Icons.archive_outlined,
              ),
              color: context.appTextSecondary,
              tooltip: _isArchived
                  ? strings.notesUnarchive
                  : strings.notesArchive,
              onPressed: () => setState(() => _isArchived = !_isArchived),
            ),
          IconButton(
            icon: Icon(_isPinned ? Icons.push_pin : Icons.push_pin_outlined),
            color: _isPinned ? context.appWarning : context.appTextSecondary,
            tooltip: _isPinned ? strings.notesUnpin : strings.notesPin,
            onPressed: () => setState(() => _isPinned = !_isPinned),
          ),
        ],
      ),
      body: AppResponsiveFormScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title Field
                ExcludeSemantics(
                  child: Text(
                    strings.notesTitleField,
                    style: AppTypography.labelLarge.copyWith(
                      color: context.appTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  label: strings.notesTitleField,
                  child: TextFormField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      hintText: strings.notesTitleHint,
                      prefixIcon: Icon(Icons.title, color: context.appPrimary),
                    ),
                    style: AppTypography.bodyMedium,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return strings.notesTitleRequired;
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                // Content Field
                ExcludeSemantics(
                  child: Text(
                    strings.notesContentField,
                    style: AppTypography.labelLarge.copyWith(
                      color: context.appTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  label: strings.notesContentField,
                  child: TextFormField(
                    controller: _contentController,
                    minLines: 5,
                    maxLines: 15,
                    decoration: InputDecoration(
                      hintText: strings.notesContentHint,
                      prefixIcon: Icon(
                        Icons.description,
                        color: context.appPrimary,
                      ),
                      alignLabelWithHint: true,
                    ),
                    style: AppTypography.bodyMedium,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return strings.notesContentRequired;
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      elevation: _isSaving ? 0 : AppElevation.sm,
                      disabledBackgroundColor: context.appDisabledBackground,
                      disabledForegroundColor: context.appTextTertiary,
                    ),
                    child: AnimatedSwitcher(
                      duration: AppMotion.shortDuration,
                      switchInCurve: AppMotion.curve,
                      switchOutCurve: AppMotion.curve,
                      child: _isSaving
                          ? SizedBox(
                              key: const ValueKey('note-saving'),
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            )
                          : Text(
                              key: ValueKey(
                                _isEdit
                                    ? 'note-update-label'
                                    : 'note-create-label',
                              ),
                              _isEdit
                                  ? strings.notesUpdate
                                  : strings.notesCreate,
                              style: AppTypography.labelLarge,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
