import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_icon_action_button.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/widgets/destructive_confirmation.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/application/note_filters.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/domain/services/note_metrics_calculator.dart';
import 'package:nuvora/features/notes/presentation/screens/create_note_screen.dart';
import 'package:nuvora/features/notes/presentation/widgets/note_filters_sheet.dart';
import 'package:nuvora/features/notes/presentation/widgets/note_item.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  NoteFilters _filters = const NoteFilters();
  late final TextEditingController _searchController;

  bool get _showArchived => _filters.archive == NoteArchiveFilter.archived;
  bool get _showAll => _filters.archive == NoteArchiveFilter.all;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(noteSearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final horizontalPadding = AppResponsive.pagePadding(context);
    final maxWidth = AppResponsive.maxContentWidth(context);
    final titleScale = AppResponsive.titleScale(context);
    final headerHeight = AppResponsive.isMobile(context) ? 220.0 : 168.0;
    final motionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.duration,
    );
    final motionCurve = AppMotion.resolvedCurve(context, AppMotion.curve);

    final notesAsync = _showAll
        ? ref.watch(allNotesProvider)
        : _showArchived
        ? ref.watch(archivedNotesProvider)
        : ref.watch(activeNotesProvider);
    final searchQuery = ref.watch(noteSearchQueryProvider);

    if (_searchController.text != searchQuery) {
      _searchController.text = searchQuery;
    }

    final noteCount = notesAsync.maybeWhen(
      data: (notes) => _filters.applyTo(notes).length,
      orElse: () => null,
    );
    final notesState = notesAsync.when(
      data: (notes) => _NotesBody(
        key: ValueKey(
          'notes-data-${notes.length}-$searchQuery-${_filters.archive}',
        ),
        notes: _filters.applyTo(notes),
        unfilteredCount: notes.length,
        hasActiveFilters: _filters.hasActiveFilters,
        hasSearch: !_showArchived && searchQuery.isNotEmpty,
        isArchivedView: _showArchived,
        isAllView: _showAll,
        onClearSearch: () {
          _searchController.clear();
          ref.read(noteSearchQueryProvider.notifier).state = '';
        },
        onClearFilters: _clearFilters,
      ),
      loading: () => _LoadingState(
        key: ValueKey('notes-loading-${_filters.archive}'),
        label: _showArchived
            ? strings.notesLoadingArchived
            : strings.notesLoading,
      ),
      error: (error, stack) {
        const AppLogger('Notes').error('Could not load notes', error, stack);
        return _ErrorState(
          key: ValueKey('notes-error-${_filters.archive}'),
          title: _showArchived
              ? strings.notesErrorArchived
              : strings.notesError,
          onRetry: () {
            ref.invalidate(activeNotesProvider);
            ref.invalidate(archivedNotesProvider);
            ref.invalidate(allNotesProvider);
          },
        );
      },
    );

    final lifecycleTabs = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: AppSpacing.sm,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          ChoiceChip(
            key: const ValueKey('notes-filter-all'),
            label: Text(strings.notesAll),
            selected: _showAll,
            onSelected: (selected) {
              if (!selected) return;
              setState(() {
                _filters = _filters.copyWith(archive: NoteArchiveFilter.all);
              });
            },
          ),
          ChoiceChip(
            key: const ValueKey('notes-filter-active'),
            label: Text(strings.notesActive),
            selected: !_showArchived && !_showAll,
            onSelected: (selected) {
              if (!selected) return;
              setState(() {
                _filters = _filters.copyWith(archive: NoteArchiveFilter.active);
              });
            },
          ),
          ChoiceChip(
            key: const ValueKey('notes-filter-archived'),
            label: Text(strings.notesArchived),
            selected: _showArchived,
            onSelected: (selected) {
              if (!selected) return;
              setState(() {
                _filters = _filters.copyWith(
                  archive: NoteArchiveFilter.archived,
                );
              });
            },
          ),
        ],
      ),
    );
    final filterControls = Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        0,
        horizontalPadding,
        AppSpacing.sm,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          OutlinedButton.icon(
            key: const ValueKey('notes-open-filters'),
            onPressed: _openFilters,
            icon: const Icon(Icons.tune),
            label: Text(
              _filters.activeFilterCount == 0
                  ? strings.notesFilters
                  : strings.notesFilterCount(_filters.activeFilterCount),
            ),
          ),
          if (noteCount != null)
            Text(
              strings.notesResults(noteCount),
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          if (_filters.hasActiveFilters)
            TextButton.icon(
              key: const ValueKey('notes-clear-filters'),
              onPressed: _clearFilters,
              icon: const Icon(Icons.clear_all),
              label: Text(strings.clearAll),
            ),
        ],
      ),
    );

    return Scaffold(
      body: FadeSlideIn(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  floating: true,
                  elevation: 0,
                  backgroundColor: Colors.transparent,
                  title: const SizedBox.shrink(),
                  bottom: PreferredSize(
                    preferredSize: Size.fromHeight(headerHeight),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        0,
                        horizontalPadding,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            decoration: BoxDecoration(
                              color: context.appSurface,
                              borderRadius: BorderRadius.circular(AppRadius.xl),
                              border: Border.all(color: context.appBorder),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _showArchived
                                            ? strings.notesArchivedTitle
                                            : _showAll
                                            ? strings.notesAll
                                            : strings.navigationNotes,
                                        style: AppTypography.displaySmall
                                            .copyWith(
                                              fontSize:
                                                  AppTypography
                                                      .displaySmall
                                                      .fontSize! *
                                                  titleScale,
                                            ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        _showArchived
                                            ? strings.notesArchivedSubtitle
                                            : _showAll
                                            ? strings.notesAllSubtitle
                                            : strings.notesSubtitle,
                                        style: AppTypography.bodySmall.copyWith(
                                          color: context.appTextSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (noteCount != null)
                                  AnimatedContainer(
                                    duration: AppMotion.duration,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.sm,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.appSurfaceSecondary,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.full,
                                      ),
                                    ),
                                    child: Text(
                                      _showArchived
                                          ? strings.notesArchivedCount(
                                              noteCount,
                                            )
                                          : strings.notesCount(noteCount),
                                      style: AppTypography.labelSmall.copyWith(
                                        color: context.appTextSecondary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            decoration: BoxDecoration(
                              color: context.appSurface,
                              borderRadius: BorderRadius.circular(AppRadius.xl),
                              border: Border.all(color: context.appBorder),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) =>
                                  ref
                                          .read(
                                            noteSearchQueryProvider.notifier,
                                          )
                                          .state =
                                      value,
                              decoration: InputDecoration(
                                hintText: strings.notesSearch,
                                prefixIcon: Padding(
                                  padding: const EdgeInsets.only(
                                    left: AppSpacing.sm,
                                  ),
                                  child: Icon(
                                    Icons.search,
                                    color: context.appTextSecondary.withValues(
                                      alpha: 0.9,
                                    ),
                                  ),
                                ),
                                suffixIcon: searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear, size: 20),
                                        tooltip: strings.clearSearch,
                                        color: context.appTextSecondary,
                                        onPressed: () {
                                          _searchController.clear();
                                          ref
                                                  .read(
                                                    noteSearchQueryProvider
                                                        .notifier,
                                                  )
                                                  .state =
                                              '';
                                        },
                                      )
                                    : null,
                                prefixIconConstraints: const BoxConstraints(
                                  minWidth: 44,
                                  minHeight: 44,
                                ),
                                filled: true,
                                fillColor: context.appSurfaceSecondary,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.md,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.xl,
                                  ),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.xl,
                                  ),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.xl,
                                  ),
                                  borderSide: BorderSide(
                                    color: context.appBorder,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      lifecycleTabs,
                      filterControls,
                      AnimatedSwitcher(
                        duration: motionDuration,
                        switchInCurve: motionCurve,
                        switchOutCurve: motionCurve,
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: AppMotion.subtleOffset,
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: notesState,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(
            context,
          ).push(AppPageRoute<void>(builder: (_) => const CreateNoteScreen()));
          ref.invalidate(notesProvider);
          ref.invalidate(activeNotesProvider);
          ref.invalidate(unfilteredActiveNotesProvider);
          ref.invalidate(archivedNotesProvider);
          ref.invalidate(allNotesProvider);
        },
        backgroundColor: context.appSurface,
        foregroundColor: context.appTextPrimary,
        elevation: AppElevation.md,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: context.appBorder),
        ),
        icon: Icon(Icons.add, color: context.appPrimary),
        label: Text(strings.notesNew),
      ),
    );
  }

  Future<void> _openFilters() async {
    final filters = await showModalBottomSheet<NoteFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => NoteFiltersSheet(initialFilters: _filters),
    );
    if (filters == null || !mounted) return;
    setState(() => _filters = filters);
  }

  void _clearFilters() {
    setState(() => _filters = const NoteFilters());
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppLoadingState(label: label);
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({super.key, required this.title, this.onRetry});

  final String title;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 60),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: context.appError.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(
                  color: context.appError.withValues(alpha: 0.2),
                ),
              ),
              child: Icon(
                Icons.error_outline,
                size: 40,
                color: context.appError,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: AppTypography.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppLocalizations.of(context)!.loadDataRetry,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(AppLocalizations.of(context)!.retry),
              ),
            ],
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}

class _NotesBody extends ConsumerWidget {
  const _NotesBody({
    super.key,
    required this.notes,
    required this.unfilteredCount,
    required this.hasSearch,
    required this.hasActiveFilters,
    this.isArchivedView = false,
    this.isAllView = false,
    this.onClearSearch,
    this.onClearFilters,
  });

  final List<Note> notes;
  final int unfilteredCount;
  final bool hasSearch;
  final bool hasActiveFilters;
  final bool isArchivedView;
  final bool isAllView;
  final VoidCallback? onClearSearch;
  final VoidCallback? onClearFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final horizontalPadding = AppResponsive.pagePadding(context);
    final pinnedColumns = AppResponsive.adaptiveColumns(
      context,
      mobile: 1,
      tablet: 2,
      desktop: 3,
    );

    if (notes.isEmpty) {
      if (hasActiveFilters && unfilteredCount > 0) {
        return AppEmptyState(
          key: const ValueKey('notes-filtered-empty'),
          icon: Icons.filter_alt_off_outlined,
          title: strings.notesNoMatch,
          detail: strings.notesNoMatchDetail,
          description: strings.notesAdjustFilters,
          button: onClearFilters != null
              ? TextButton.icon(
                  key: const ValueKey('notes-clear-filters-empty'),
                  onPressed: onClearFilters,
                  icon: const Icon(Icons.clear_all),
                  label: Text(strings.clearFilters),
                )
              : null,
        );
      }

      if (isArchivedView) {
        return AppEmptyState(
          key: const ValueKey('notes-archived-empty'),
          icon: Icons.archive_outlined,
          title: strings.notesNoArchived,
          detail: strings.notesNoArchivedYet,
          description: strings.notesArchivedReference,
        );
      }

      if (hasSearch) {
        return AppEmptyState(
          key: ValueKey('notes-empty-$hasSearch'),
          icon: Icons.search_off_outlined,
          title: strings.notesNotFound,
          description: strings.notesAdjustSearch,
          button: onClearSearch != null
              ? ElevatedButton.icon(
                  onPressed: onClearSearch,
                  icon: const Icon(Icons.clear),
                  label: Text(strings.clearSearch),
                )
              : null,
        );
      }

      return AppEmptyState(
        key: ValueKey('notes-empty-$hasSearch'),
        icon: Icons.note_outlined,
        title: strings.notesFirstIdea,
        detail: strings.notesNoneYet,
        description: strings.notesCreateFirst,
        button: ElevatedButton.icon(
          onPressed: () async {
            await Navigator.of(context).push(
              AppPageRoute<void>(builder: (_) => const CreateNoteScreen()),
            );
            ref.invalidate(notesProvider);
            ref.invalidate(activeNotesProvider);
            ref.invalidate(unfilteredActiveNotesProvider);
            ref.invalidate(archivedNotesProvider);
            ref.invalidate(allNotesProvider);
          },
          icon: const Icon(Icons.lightbulb_outline),
          label: Text(strings.notesCreateFirst),
        ),
      );
    }

    final pinnedNotes = notes.where((note) => note.isPinned).toList();
    final recentNotes = [...notes]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final recentUnpinnedNotes = recentNotes
        .where((note) => !note.isPinned)
        .toList();
    final suggestedReviewCount = recentNotes.take(3).length;
    final recentCount = const NoteMetricsCalculator().getRecentNotesCount(
      notes,
      now: DateTime.now(),
    );

    if (isAllView) {
      final activeNotes = recentNotes
          .where((note) => !note.archived)
          .toList(growable: false);
      final archivedNotes = recentNotes
          .where((note) => note.archived)
          .toList(growable: false);
      return Padding(
        key: const ValueKey('notes-all-content'),
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (activeNotes.isNotEmpty)
              _allNotesSection(
                context,
                ref,
                title: strings.notesActiveSection,
                notes: activeNotes,
                archived: false,
              ),
            if (archivedNotes.isNotEmpty)
              _allNotesSection(
                context,
                ref,
                title: strings.notesArchivedSection,
                notes: archivedNotes,
                archived: true,
              ),
          ],
        ),
      );
    }

    if (isArchivedView) {
      return Padding(
        key: const ValueKey('notes-archived-content'),
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (pinnedNotes.isNotEmpty) ...[
              _SectionHeader(
                title: strings.notesPinnedArchived,
                icon: Icons.push_pin_outlined,
                count: pinnedNotes.length,
              ),
              const SizedBox(height: AppSpacing.md),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: pinnedColumns,
                  crossAxisSpacing: AppSpacing.md,
                  mainAxisSpacing: AppSpacing.md,
                  childAspectRatio: 1.05,
                ),
                itemCount: pinnedNotes.length,
                itemBuilder: (context, index) {
                  final note = pinnedNotes[index];
                  return _PinnedNoteCard(
                    note: note,
                    onTap: () => _openEditNote(context, ref, note),
                    onDelete: () => _deleteNote(context, ref, note),
                    onTogglePin: () => _togglePin(context, ref, note),
                    onToggleArchive: () => _toggleArchive(context, ref, note),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              _SectionHeader(
                title: strings.notesOtherArchived,
                icon: Icons.archive_outlined,
                count: recentUnpinnedNotes.length,
              ),
            ] else ...[
              _SectionHeader(
                title: strings.notesArchivedSection,
                icon: Icons.archive_outlined,
                count: notes.length,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: isArchivedView && pinnedNotes.isNotEmpty
                  ? recentUnpinnedNotes.length
                  : notes.length,
              itemBuilder: (context, index) {
                final note = isArchivedView && pinnedNotes.isNotEmpty
                    ? recentUnpinnedNotes[index]
                    : notes[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: NoteItem(
                    key: ValueKey(note.id),
                    note: note,
                    onTap: () => _openEditNote(context, ref, note),
                    onDelete: () => _deleteNote(context, ref, note),
                    onTogglePin: () => _togglePin(context, ref, note),
                    onToggleArchive: () => _toggleArchive(context, ref, note),
                    onAddReminder: () => _openCreateReminder(context, note),
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    return Padding(
      key: const ValueKey('notes-content'),
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: context.appBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.notesSummary, style: AppTypography.headlineMedium),
                const SizedBox(height: AppSpacing.md),
                _SummaryRow(
                  label: strings.notesYouHave,
                  value: number.format(notes.length),
                ),
                const SizedBox(height: AppSpacing.sm),
                _SummaryRow(
                  label: strings.notesPinnedIdeas,
                  value: number.format(pinnedNotes.length),
                ),
                const SizedBox(height: AppSpacing.sm),
                _SummaryRow(
                  label: strings.notesCreatedRecently,
                  value: number.format(recentCount),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (pinnedNotes.isNotEmpty) ...[
            _SectionHeader(
              title: strings.notesPinned,
              icon: Icons.push_pin_outlined,
              count: pinnedNotes.length,
            ),
            const SizedBox(height: AppSpacing.md),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: pinnedColumns,
                crossAxisSpacing: AppSpacing.md,
                mainAxisSpacing: AppSpacing.md,
                childAspectRatio: 1.05,
              ),
              itemCount: pinnedNotes.length,
              itemBuilder: (context, index) {
                final note = pinnedNotes[index];
                return _PinnedNoteCard(
                  note: note,
                  onTap: () => _openEditNote(context, ref, note),
                  onDelete: () => _deleteNote(context, ref, note),
                  onTogglePin: () => _togglePin(context, ref, note),
                  onToggleArchive: () => _toggleArchive(context, ref, note),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          _SectionHeader(
            title: strings.notesRecent,
            icon: Icons.history,
            count: recentUnpinnedNotes.length,
          ),
          const SizedBox(height: AppSpacing.md),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recentUnpinnedNotes.length,
            itemBuilder: (context, index) {
              final note = recentUnpinnedNotes[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: NoteItem(
                  key: ValueKey(note.id),
                  note: note,
                  onTap: () => _openEditNote(context, ref, note),
                  onDelete: () => _deleteNote(context, ref, note),
                  onTogglePin: () => _togglePin(context, ref, note),
                  onToggleArchive: () => _toggleArchive(context, ref, note),
                  onAddReminder: () => _openCreateReminder(context, note),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionHeader(
            title: strings.notesReview,
            icon: Icons.lightbulb_outline,
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: context.appSurfaceSecondary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: context.appBorder),
            ),
            child: Text(
              strings.notesReviewCount(suggestedReviewCount),
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _allNotesSection(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required List<Note> notes,
    required bool archived,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: title,
          icon: archived ? Icons.archive_outlined : Icons.notes_outlined,
          count: notes.length,
        ),
        const SizedBox(height: AppSpacing.md),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: notes.length,
          itemBuilder: (context, index) {
            final note = notes[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: NoteItem(
                key: ValueKey(note.id),
                note: note,
                onTap: () => _openEditNote(context, ref, note),
                onDelete: () => _deleteNote(context, ref, note),
                onTogglePin: () => _togglePin(context, ref, note),
                onToggleArchive: () => _toggleArchive(context, ref, note),
                onAddReminder: () => _openCreateReminder(context, note),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  Future<void> _deleteNote(
    BuildContext context,
    WidgetRef ref,
    Note note,
  ) async {
    final confirmed = await showDestructiveConfirmation(
      context,
      title: AppLocalizations.of(context)!.notesDeleteTitle,
      message: AppLocalizations.of(context)!.notesDeleteMessage,
      cancelLabel: AppLocalizations.of(context)!.cancel,
      deleteLabel: AppLocalizations.of(context)!.delete,
    );
    if (!confirmed || !context.mounted) return;
    try {
      HapticFeedback.mediumImpact();
      await ref
          .read(noteControllerProvider)
          .deleteNote(note.id, dataGeneration: note.dataGeneration);
      ref.invalidate(notesProvider);
      ref.invalidate(activeNotesProvider);
      ref.invalidate(unfilteredActiveNotesProvider);
      ref.invalidate(archivedNotesProvider);
      ref.invalidate(allNotesProvider);
    } catch (_) {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.notesDeleteError,
        );
      }
    }
  }

  Future<void> _togglePin(
    BuildContext context,
    WidgetRef ref,
    Note note,
  ) async {
    try {
      HapticFeedback.selectionClick();
      await ref.read(noteControllerProvider).togglePin(note);
      ref.invalidate(notesProvider);
      ref.invalidate(activeNotesProvider);
      ref.invalidate(unfilteredActiveNotesProvider);
      ref.invalidate(archivedNotesProvider);
      ref.invalidate(allNotesProvider);
    } catch (_) {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          note.isPinned
              ? AppLocalizations.of(context)!.notesUnpinError
              : AppLocalizations.of(context)!.notesPinError,
        );
      }
    }
  }

  Future<void> _toggleArchive(
    BuildContext context,
    WidgetRef ref,
    Note note,
  ) async {
    final willArchive = !note.archived;
    try {
      HapticFeedback.selectionClick();
      if (willArchive) {
        await ref.read(noteControllerProvider).archiveNote(note);
      } else {
        await ref.read(noteControllerProvider).unarchiveNote(note);
      }
      ref.invalidate(notesProvider);
      ref.invalidate(activeNotesProvider);
      ref.invalidate(unfilteredActiveNotesProvider);
      ref.invalidate(archivedNotesProvider);
      ref.invalidate(allNotesProvider);
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          willArchive
              ? AppLocalizations.of(context)!.notesArchiveSuccess
              : AppLocalizations.of(context)!.notesUnarchiveSuccess,
        );
      }
    } catch (_) {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          willArchive
              ? AppLocalizations.of(context)!.notesArchiveError
              : AppLocalizations.of(context)!.notesUnarchiveError,
        );
      }
    }
  }

  Future<void> _openEditNote(
    BuildContext context,
    WidgetRef ref,
    Note note,
  ) async {
    await Navigator.of(context).push(
      AppPageRoute<void>(builder: (_) => CreateNoteScreen(initialNote: note)),
    );
    ref.invalidate(notesProvider);
    ref.invalidate(activeNotesProvider);
    ref.invalidate(unfilteredActiveNotesProvider);
    ref.invalidate(archivedNotesProvider);
    ref.invalidate(allNotesProvider);
  }

  void _openCreateReminder(BuildContext context, Note note) {
    Navigator.of(context).push(
      AppPageRoute(
        builder: (_) => CreateReminderScreen(
          relatedItemId: note.id,
          relatedItemGeneration: note.dataGeneration,
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: AppTypography.bodyMedium.copyWith(
            color: context.appTextSecondary,
          ),
        ),
        const Spacer(),
        Text(value, style: AppTypography.labelLarge),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon, this.count});

  final String title;
  final IconData icon;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: context.appPrimary),
        const SizedBox(width: AppSpacing.sm),
        Text(title, style: AppTypography.headlineSmall),
        if (count != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: context.appSurfaceSecondary,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: Text(
              NumberFormat.decimalPattern(
                Localizations.localeOf(context).toString(),
              ).format(count),
              style: AppTypography.labelSmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PinnedNoteCard extends StatelessWidget {
  const _PinnedNoteCard({
    required this.note,
    required this.onTap,
    required this.onDelete,
    required this.onTogglePin,
    this.onToggleArchive,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onTogglePin;
  final VoidCallback? onToggleArchive;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: context.appSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: context.appBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIconActionButton(
                    icon: Icons.push_pin,
                    label: strings.notesUnpinNamed(note.title),
                    color: context.appWarning,
                    onPressed: onTogglePin,
                  ),
                  AppIconActionButton(
                    icon: note.archived
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                    label: note.archived
                        ? strings.notesUnarchiveNamed(note.title)
                        : strings.notesArchiveNamed(note.title),
                    onPressed: onToggleArchive,
                  ),
                  const Spacer(),
                  AppIconActionButton(
                    icon: Icons.close,
                    label: strings.notesDeletePinnedNamed(note.title),
                    onPressed: onDelete,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                note.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Expanded(
                child: Text(
                  note.content,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: context.appSurfaceSecondary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  formatNoteUpdatedDate(context, note.updatedAt),
                  style: AppTypography.labelSmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
