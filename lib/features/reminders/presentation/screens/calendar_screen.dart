import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/widgets/destructive_confirmation.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/presentation/screens/create_note_screen.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/application/reminder_filters.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/reminders/presentation/widgets/reminder_filters_sheet.dart';
import 'package:nuvora/features/reminders/presentation/widgets/reminder_item.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  ReminderFilters _filters = const ReminderFilters();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final horizontalPadding = AppResponsive.pagePadding(context);
    final maxWidth = AppResponsive.maxContentWidth(context);
    final titleScale = AppResponsive.titleScale(context);
    final motionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.duration,
    );
    final motionCurve = AppMotion.resolvedCurve(context, AppMotion.curve);

    final remindersAsync = ref.watch(remindersProvider);
    final reminderCount = remindersAsync.maybeWhen(
      data: (items) => items.length,
      orElse: () => null,
    );

    final bodyContent = remindersAsync.when(
      data: (reminders) {
        final filteredReminders = _filters.applyTo(reminders);
        final activeReminders = filteredReminders
            .where((reminder) => reminder.isActive)
            .toList(growable: false);
        final inactiveReminders = filteredReminders
            .where((reminder) => !reminder.isActive)
            .toList(growable: false);

        return Column(
          key: ValueKey('reminders-data-${filteredReminders.length}'),
          mainAxisSize: MainAxisSize.min,
          children: [
            _FilterControls(
              filters: _filters,
              resultCount: filteredReminders.length,
              onOpen: _openFilters,
              onClear: _clearFilters,
            ),
            if (reminders.isEmpty)
              AppEmptyState(
                key: const ValueKey('reminders-empty'),
                icon: Icons.notifications_none_outlined,
                title: strings.remindersEmpty,
                detail: strings.remindersNoneScheduled,
                description: strings.remindersEmptyDescription,
              )
            else if (filteredReminders.isEmpty)
              AppEmptyState(
                key: const ValueKey('reminders-filtered-empty'),
                icon: Icons.filter_alt_off_outlined,
                title: strings.remindersNoMatch,
                detail: strings.remindersNoMatchDetail,
                description: strings.remindersAdjustFilters,
                button: TextButton.icon(
                  key: const ValueKey('reminders-clear-filters-empty'),
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.clear_all),
                  label: Text(strings.clearFilters),
                ),
              )
            else
              ListView(
                key: ValueKey('reminders-list-${filteredReminders.length}'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: AppSpacing.md,
                ),
                children: [
                  if (activeReminders.isNotEmpty) ...[
                    _SectionHeader(
                      title: strings.remindersUpcoming,
                      icon: Icons.access_time,
                      count: activeReminders.length,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ...activeReminders.map(
                      (reminder) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: ReminderItem(
                          key: ValueKey(reminder.id),
                          reminder: reminder,
                          onTap: () => _navigateToEdit(context, reminder),
                          onToggleActive: (value) =>
                              _toggleActive(context, ref, reminder, value),
                          onDelete: () =>
                              _deleteReminder(context, ref, reminder),
                          onTapRelatedItem: () =>
                              _openRelatedItem(context, ref, reminder),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (inactiveReminders.isNotEmpty) ...[
                    _SectionHeader(
                      title: strings.remindersInactive,
                      icon: Icons.notifications_off_outlined,
                      count: inactiveReminders.length,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ...inactiveReminders.map(
                      (reminder) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: ReminderItem(
                          key: ValueKey(reminder.id),
                          reminder: reminder,
                          onTap: () => _navigateToEdit(context, reminder),
                          onToggleActive: (value) =>
                              _toggleActive(context, ref, reminder, value),
                          onDelete: () =>
                              _deleteReminder(context, ref, reminder),
                          onTapRelatedItem: () =>
                              _openRelatedItem(context, ref, reminder),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
          ],
        );
      },
      loading: () => const _LoadingState(key: ValueKey('reminders-loading')),
      error: (error, stack) {
        const AppLogger(
          'Reminders',
        ).error('Could not load reminders', error, stack);
        return _ErrorState(
          key: const ValueKey('reminders-error'),
          onRetry: () => ref.invalidate(remindersProvider),
        );
      },
    );

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(
            context,
          ).push(AppPageRoute(builder: (_) => const CreateReminderScreen()));
        },
        icon: const Icon(Icons.add),
        label: Text(strings.remindersCreate),
      ),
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
                    preferredSize: Size.fromHeight(
                      AppResponsive.isMobile(context) ? 124 : 100,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        0,
                        horizontalPadding,
                        AppSpacing.lg,
                      ),
                      child: Container(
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    strings.remindersTitle,
                                    style: AppTypography.displaySmall.copyWith(
                                      fontSize:
                                          AppTypography.displaySmall.fontSize! *
                                          titleScale,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    strings.remindersSubtitle,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: context.appTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (reminderCount != null)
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
                                  strings.remindersTotal(reminderCount),
                                  style: AppTypography.labelSmall.copyWith(
                                    color: context.appTextSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: AnimatedSwitcher(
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
                    child: bodyContent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openFilters() async {
    final selectedFilters = await showModalBottomSheet<ReminderFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appSurface,
      builder: (_) => ReminderFiltersSheet(initialFilters: _filters),
    );
    if (!mounted || selectedFilters == null) return;
    setState(() => _filters = selectedFilters);
  }

  void _clearFilters() {
    setState(() => _filters = const ReminderFilters());
  }

  Future<void> _toggleActive(
    BuildContext context,
    WidgetRef ref,
    Reminder reminder,
    bool isActive,
  ) async {
    try {
      HapticFeedback.selectionClick();
      await ref
          .read(reminderControllerProvider)
          .setReminderActive(
            reminderId: reminder.id,
            isActive: isActive,
            dataGeneration: reminder.dataGeneration,
          );
      ref.invalidate(remindersProvider);
    } catch (_) {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.remindersUpdateError,
        );
      }
    }
  }

  void _navigateToEdit(BuildContext context, Reminder reminder) {
    Navigator.of(context).push(
      AppPageRoute(
        builder: (_) => CreateReminderScreen(initialReminder: reminder),
      ),
    );
  }

  Future<void> _openRelatedItem(
    BuildContext context,
    WidgetRef ref,
    Reminder reminder,
  ) async {
    if (reminder.relatedItemId == null) {
      AppFeedback.showSnackBar(
        context,
        AppLocalizations.of(context)!.remindersNoRelated,
      );
      return;
    }

    final relatedItemId = reminder.relatedItemId!;

    // Try to find as Task first
    try {
      final allTasks = await ref.read(taskControllerProvider).loadTasks();
      Task? task;
      try {
        task = allTasks.firstWhere((t) => t.id == relatedItemId);
      } catch (_) {
        task = null;
      }

      if (task != null && context.mounted) {
        Navigator.of(
          context,
        ).push(AppPageRoute(builder: (_) => TaskDetailScreen(task: task!)));
        return;
      }
    } catch (_) {}

    // Try to find as Note
    try {
      final allNotes = await ref.read(noteControllerProvider).loadNotes();
      Note? note;
      try {
        note = allNotes.firstWhere((n) => n.id == relatedItemId);
      } catch (_) {
        note = null;
      }

      if (note != null && context.mounted) {
        Navigator.of(context).push(
          AppPageRoute(builder: (_) => CreateNoteScreen(initialNote: note)),
        );
        return;
      }
    } catch (_) {}

    if (context.mounted) {
      AppFeedback.showSnackBar(
        context,
        AppLocalizations.of(context)!.remindersRelatedNotFound,
      );
    }
  }

  Future<void> _deleteReminder(
    BuildContext context,
    WidgetRef ref,
    Reminder reminder,
  ) async {
    final confirmed = await showDestructiveConfirmation(
      context,
      title: AppLocalizations.of(context)!.remindersDeleteTitle,
      message: AppLocalizations.of(context)!.remindersDeleteMessage,
      cancelLabel: AppLocalizations.of(context)!.cancel,
      deleteLabel: AppLocalizations.of(context)!.delete,
    );
    if (!confirmed || !context.mounted) return;
    try {
      HapticFeedback.mediumImpact();
      await ref
          .read(reminderControllerProvider)
          .deleteReminder(reminder.id, dataGeneration: reminder.dataGeneration);
      ref.invalidate(remindersProvider);
    } catch (_) {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.remindersDeleteError,
        );
      }
    }
  }
}

typedef CalendarScreen = RemindersScreen;

class _FilterControls extends StatelessWidget {
  const _FilterControls({
    required this.filters,
    required this.resultCount,
    required this.onOpen,
    required this.onClear,
  });

  final ReminderFilters filters;
  final int resultCount;
  final VoidCallback onOpen;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppResponsive.pagePadding(context),
        AppSpacing.sm,
        AppResponsive.pagePadding(context),
        0,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          OutlinedButton.icon(
            key: const ValueKey('reminders-open-filters'),
            onPressed: onOpen,
            icon: const Icon(Icons.tune),
            label: Text(
              filters.activeFilterCount == 0
                  ? strings.notesFilters
                  : strings.notesFilterCount(filters.activeFilterCount),
            ),
          ),
          Text(
            strings.notesResults(resultCount),
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          if (filters.hasActiveFilters)
            TextButton.icon(
              key: const ValueKey('reminders-clear-filters'),
              onPressed: onClear,
              icon: const Icon(Icons.clear_all),
              label: Text(strings.clearAll),
            ),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return AppLoadingState(
      label: AppLocalizations.of(context)!.homeRemindersLoading,
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({super.key, this.onRetry});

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
              AppLocalizations.of(context)!.remindersError,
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
