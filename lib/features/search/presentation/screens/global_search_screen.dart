import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/presentation/screens/create_note_screen.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/search/application/global_search_controller.dart';
import 'package:nuvora/features/search/application/global_search_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';

class GlobalSearchScreen extends ConsumerStatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  ConsumerState<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends ConsumerState<GlobalSearchScreen> {
  static const Duration _debounceDuration = Duration(milliseconds: 300);
  static const int _maxRecentQueries = 5;
  static final AppLogger _log = AppLogger('GlobalSearchScreen');

  final TextEditingController _queryController = TextEditingController();
  final List<String> _recentQueries = <String>[];
  Timer? _debounce;
  String? _activeQuery;
  bool _isDebouncing = false;
  bool? _isTabActive;

  @override
  void dispose() {
    _debounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasTabActive = _isTabActive;
    final isTabActive = TickerMode.valuesOf(context).enabled;
    _isTabActive = isTabActive;

    final query = _activeQuery;
    if (wasTabActive != false ||
        !isTabActive ||
        query == null ||
        query.isEmpty) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isTabActive != true || _activeQuery != query) return;
      ref.invalidate(globalSearchResultsProvider(query));
    });
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      setState(() {
        _activeQuery = '';
        _isDebouncing = false;
      });
      return;
    }
    if (query == _activeQuery && !_isDebouncing) return;

    setState(() {
      _activeQuery = null;
      _isDebouncing = true;
    });
    _debounce = Timer(_debounceDuration, () {
      if (!mounted) return;
      setState(() {
        _activeQuery = query;
        _isDebouncing = false;
      });
      _rememberRecentQuery(query);
    });
  }

  void _submitQuery(String value) {
    _debounce?.cancel();
    final query = value.trim();
    setState(() {
      _activeQuery = query;
      _isDebouncing = false;
    });
    _rememberRecentQuery(query);
  }

  void _clearQuery() {
    _queryController.clear();
    _onQueryChanged('');
  }

  void _rememberRecentQuery(String query) {
    final normalizedQuery = query.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normalizedQuery.isEmpty) return;
    final normalizedKey = normalizedQuery.toLowerCase();
    setState(() {
      _recentQueries.removeWhere(
        (recent) => recent.toLowerCase() == normalizedKey,
      );
      _recentQueries.insert(0, normalizedQuery);
      if (_recentQueries.length > _maxRecentQueries) {
        _recentQueries.removeRange(_maxRecentQueries, _recentQueries.length);
      }
    });
  }

  void _repeatRecentQuery(String query) {
    _queryController.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _submitQuery(query);
  }

  void _removeRecentQuery(String query) {
    setState(() => _recentQueries.remove(query));
  }

  void _clearRecentQueries() {
    setState(_recentQueries.clear);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final horizontalPadding = AppResponsive.pagePadding(context);
    final maxWidth = AppResponsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Global Search',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Search tasks, notes, and reminders.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: _queryController,
                    onChanged: _onQueryChanged,
                    onSubmitted: _submitQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Search',
                      hintText: 'Enter a title or keyword',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _queryController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: _clearQuery,
                              icon: const Icon(Icons.close_rounded),
                            ),
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.45,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        borderSide: BorderSide(color: scheme.outlineVariant),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(child: _buildSearchContent(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchContent(BuildContext context) {
    if (_activeQuery == null) {
      if (_isDebouncing) {
        return const _SearchLoadingState();
      }
      if (_queryController.text.trim().isEmpty) {
        return _buildRecentSearches();
      }
      return const _SearchMessageState(
        icon: Icons.search_rounded,
        title: 'Search everything',
        description: 'Find matching tasks, notes, and reminders.',
      );
    }

    if (_activeQuery!.isEmpty) {
      return _buildRecentSearches();
    }

    final query = _activeQuery!;
    return ref
        .watch(globalSearchResultsProvider(query))
        .when(
          loading: () => const _SearchLoadingState(),
          error: (error, stackTrace) => _SearchMessageState(
            icon: Icons.error_outline_rounded,
            title: 'Search failed',
            description: 'The search could not be completed. Please try again.',
            action: TextButton.icon(
              key: const ValueKey('global-search-retry'),
              onPressed: () {
                ref.invalidate(globalSearchResultsProvider(query));
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ),
          data: (results) {
            if (results.isEmpty) {
              return _SearchMessageState(
                icon: Icons.search_off_rounded,
                title: 'No results found',
                description:
                    'No matches for "$query". Try another search term.',
                action: TextButton.icon(
                  key: const ValueKey('global-search-clear-no-results'),
                  onPressed: _clearQuery,
                  icon: const Icon(Icons.clear_rounded),
                  label: const Text('Clear search'),
                ),
              );
            }
            return _SearchResultsList(
              results: results,
              onTaskTap: _openTask,
              onNoteTap: _openNote,
              onReminderTap: _openReminder,
            );
          },
        );
  }

  Widget _buildRecentSearches() {
    return _RecentSearchesState(
      queries: _recentQueries,
      onSelect: _repeatRecentQuery,
      onRemove: _removeRecentQuery,
      onClear: _clearRecentQueries,
    );
  }

  Future<void> _openTask(Task task) async {
    await _openResult<Task>(
      typeLabel: 'task',
      load: () =>
          ref.read(globalSearchControllerProvider).findTaskById(task.id),
      buildScreen: (latest) => TaskDetailScreen(task: latest),
    );
  }

  Future<void> _openNote(Note note) async {
    await _openResult<Note>(
      typeLabel: 'note',
      load: () =>
          ref.read(globalSearchControllerProvider).findNoteById(note.id),
      buildScreen: (latest) => CreateNoteScreen(initialNote: latest),
    );
  }

  Future<void> _openReminder(Reminder reminder) async {
    await _openResult<Reminder>(
      typeLabel: 'reminder',
      load: () => ref
          .read(globalSearchControllerProvider)
          .findReminderById(reminder.id),
      buildScreen: (latest) => CreateReminderScreen(initialReminder: latest),
    );
  }

  Future<void> _openResult<T>({
    required String typeLabel,
    required Future<T?> Function() load,
    required Widget Function(T item) buildScreen,
  }) async {
    try {
      final item = await load();
      if (!mounted) return;
      if (item == null) {
        AppFeedback.showSnackBar(
          context,
          'This $typeLabel is no longer available.',
        );
        _refreshSearch();
        return;
      }

      await Navigator.of(
        context,
      ).push<void>(AppPageRoute<void>(builder: (_) => buildScreen(item)));
    } catch (error, stackTrace) {
      _log.error('Could not open search result', error, stackTrace);
      if (!mounted) return;
      AppFeedback.showSnackBar(
        context,
        'Could not open this $typeLabel. Please try again.',
      );
    }
    _refreshSearch();
  }

  void _refreshSearch() {
    if (!mounted) return;
    final query = _activeQuery;
    if (query != null && query.isNotEmpty) {
      ref.invalidate(globalSearchResultsProvider(query));
    }
  }
}

class _SearchLoadingState extends StatelessWidget {
  const _SearchLoadingState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: 'Searching',
            liveRegion: true,
            child: CircularProgressIndicator(color: scheme.primary),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Searching...',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _SearchMessageState extends StatelessWidget {
  const _SearchMessageState({
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 36, color: scheme.primary),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (action != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    action!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentSearchesState extends StatelessWidget {
  const _RecentSearchesState({
    required this.queries,
    required this.onSelect,
    required this.onRemove,
    required this.onClear,
  });

  final List<String> queries;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onRemove;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (queries.isEmpty) {
      return const _SearchMessageState(
        icon: Icons.search_rounded,
        title: 'Search everything',
        description: 'Find matching tasks, notes, and reminders.',
      );
    }

    return ListView(
      key: const ValueKey('global-search-recent-list'),
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.sm,
            bottom: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Recent searches',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                key: const ValueKey('global-search-clear-recent'),
                onPressed: onClear,
                icon: const Icon(Icons.clear_all_rounded),
                label: const Text('Clear all'),
              ),
            ],
          ),
        ),
        for (final query in queries)
          ListTile(
            key: ValueKey('global-search-recent-$query'),
            minTileHeight: 56,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history_rounded),
            title: Text(query, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () => onSelect(query),
            trailing: IconButton(
              key: ValueKey('global-search-remove-recent-$query'),
              tooltip: 'Remove "$query" from recent searches',
              onPressed: () => onRemove(query),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
      ],
    );
  }
}

class _SearchResultsList extends StatelessWidget {
  const _SearchResultsList({
    required this.results,
    required this.onTaskTap,
    required this.onNoteTap,
    required this.onReminderTap,
  });

  final GlobalSearchResults results;
  final ValueChanged<Task> onTaskTap;
  final ValueChanged<Note> onNoteTap;
  final ValueChanged<Reminder> onReminderTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('global-search-results'),
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        if (results.tasks.isNotEmpty) ...[
          _SearchSectionHeader(title: 'Tasks', count: results.tasks.length),
          for (final task in results.tasks)
            _SearchResultTile(
              key: ValueKey('global-search-task-${task.id}'),
              typeLabel: 'Task',
              icon: Icons.check_circle_outline_rounded,
              title: task.title,
              subtitle: task.description,
              onTap: () => onTaskTap(task),
            ),
        ],
        if (results.notes.isNotEmpty) ...[
          _SearchSectionHeader(title: 'Notes', count: results.notes.length),
          for (final note in results.notes)
            _SearchResultTile(
              key: ValueKey('global-search-note-${note.id}'),
              typeLabel: 'Note',
              icon: Icons.note_outlined,
              title: note.title,
              subtitle: note.content,
              onTap: () => onNoteTap(note),
            ),
        ],
        if (results.reminders.isNotEmpty) ...[
          _SearchSectionHeader(
            title: 'Reminders',
            count: results.reminders.length,
          ),
          for (final reminder in results.reminders)
            _SearchResultTile(
              key: ValueKey('global-search-reminder-${reminder.id}'),
              typeLabel: 'Reminder',
              icon: Icons.notifications_none_rounded,
              title: reminder.title,
              subtitle: _reminderSubtitle(context, reminder),
              onTap: () => onReminderTap(reminder),
            ),
        ],
      ],
    );
  }

  String _reminderSubtitle(BuildContext context, Reminder reminder) {
    final description = reminder.description?.trim();
    if (description != null && description.isNotEmpty) return description;

    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatMediumDate(reminder.scheduledAt);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(reminder.scheduledAt),
    );
    return '$date - $time';
  }
}

class _SearchSectionHeader extends StatelessWidget {
  const _SearchSectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Semantics(
            container: true,
            excludeSemantics: true,
            label: '$title, $count ${count == 1 ? 'result' : 'results'}',
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(
                '$count',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSecondaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({
    super.key,
    required this.typeLabel,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String typeLabel;
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cleanedSubtitle = subtitle?.trim();
    return ListTile(
      minTileHeight: 56,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: scheme.primaryContainer,
        child: Icon(
          icon,
          color: scheme.onPrimaryContainer,
          semanticLabel: typeLabel,
        ),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: cleanedSubtitle == null || cleanedSubtitle.isEmpty
          ? null
          : Text(cleanedSubtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: scheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
