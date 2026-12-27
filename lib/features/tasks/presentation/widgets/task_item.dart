import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_icon_action_button.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class TaskItem extends StatefulWidget {
  const TaskItem({
    super.key,
    required this.task,
    this.categoryName,
    this.onTap,
    this.onDelete,
    this.onToggleArchived,
    this.onToggleCompleted,
  });

  final Task task;
  final String? categoryName;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final ValueChanged<bool>? onToggleArchived;
  final ValueChanged<bool>? onToggleCompleted;

  @override
  State<TaskItem> createState() => _TaskItemState();
}

class _TaskItemState extends State<TaskItem> {
  bool _pressed = false;

  Color _getPriorityColor() {
    switch (widget.task.priority) {
      case Priority.low:
        return AppColors.priorityLow;
      case Priority.medium:
        return AppColors.priorityMedium;
      case Priority.high:
        return AppColors.priorityHigh;
      case Priority.urgent:
        return AppColors.priorityUrgent;
    }
  }

  String _getPriorityLabel() {
    final strings = AppLocalizations.of(context)!;
    return switch (widget.task.priority) {
      Priority.low => strings.priorityLow,
      Priority.medium => strings.priorityMedium,
      Priority.high => strings.priorityHigh,
      Priority.urgent => strings.priorityUrgent,
    }.toUpperCase();
  }

  String _getPriorityExplanation() {
    switch (widget.task.priority) {
      case Priority.high:
      case Priority.urgent:
        return AppLocalizations.of(context)!.taskPrioritySoon;
      case Priority.medium:
        return AppLocalizations.of(context)!.taskPriorityLater;
      case Priority.low:
        return AppLocalizations.of(context)!.taskPriorityFlexible;
    }
  }

  String _repeatLabel() {
    switch (widget.task.repeatType) {
      case RepeatType.none:
        return AppLocalizations.of(context)!.taskRepeatNone.toUpperCase();
      case RepeatType.daily:
        return AppLocalizations.of(context)!.taskRepeatDaily.toUpperCase();
      case RepeatType.weekly:
        return AppLocalizations.of(context)!.taskRepeatWeekly.toUpperCase();
      case RepeatType.monthly:
        return AppLocalizations.of(context)!.taskRepeatMonthly.toUpperCase();
    }
  }

  String? _formatDueDate() {
    if (widget.task.dueDate == null) return null;
    final now = DateTime.now();
    final date = widget.task.dueDate!;

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return AppLocalizations.of(context)!.notesToday;
    }

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day + 1) {
      return AppLocalizations.of(context)!.remindersTomorrow;
    }

    return DateFormat.yMd(
      Localizations.localeOf(context).toString(),
    ).format(date);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final dueDate = _formatDueDate();
    final showCategory =
        widget.categoryName != null && widget.categoryName!.trim().isNotEmpty;
    final showRepeat = widget.task.repeatType != RepeatType.none;
    final showMeta =
        widget.task.priority != Priority.medium ||
        dueDate != null ||
        showCategory ||
        showRepeat;
    final isDue =
        widget.task.dueDate != null &&
        widget.task.dueDate!.isBefore(DateTime.now()) &&
        !widget.task.isCompleted;
    final completionLabel = widget.task.isCompleted
        ? strings.taskMarkIncompleteNamed(widget.task.title)
        : strings.taskMarkCompletedNamed(widget.task.title);
    final archiveLabel = widget.task.archived
        ? strings.taskUnarchiveNamed(widget.task.title)
        : strings.taskArchiveNamed(widget.task.title);
    final motionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.duration,
    );
    final shortMotionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.shortDuration,
    );
    final motionCurve = AppMotion.resolvedCurve(context, AppMotion.curve);

    return AnimatedScale(
      duration: shortMotionDuration,
      scale: _pressed ? 0.985 : 1,
      curve: motionCurve,
      child: Dismissible(
        key: ValueKey('task-${widget.task.id}'),
        background: _SwipeBackground(
          icon: Icons.check,
          label: strings.taskCompleteAction,
          color: context.appSuccess,
          alignment: Alignment.centerLeft,
        ),
        secondaryBackground: _SwipeBackground(
          icon: Icons.delete_outline,
          label: strings.delete,
          color: context.appError,
          alignment: Alignment.centerRight,
        ),
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            widget.onToggleCompleted?.call(!widget.task.isCompleted);
            return false;
          }
          widget.onDelete?.call();
          return false;
        },
        child: AnimatedContainer(
          duration: motionDuration,
          curve: motionCurve,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _pressed ? 0.08 : 0.04),
                blurRadius: _pressed ? 16 : 8,
                offset: Offset(0, _pressed ? 8 : 4),
              ),
            ],
          ),
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: BorderSide(
                color: isDue
                    ? context.appError.withValues(alpha: 0.2)
                    : context.appBorder,
                width: 1,
              ),
            ),
            child: AnimatedContainer(
              duration: motionDuration,
              curve: motionCurve,
              decoration: BoxDecoration(
                color: widget.task.isCompleted
                    ? context.appSurfaceSecondary
                    : context.appSurface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: InkWell(
                onTap: widget.onTap,
                onTapDown: (_) => setState(() => _pressed = true),
                onTapCancel: () => setState(() => _pressed = false),
                onTapUp: (_) => setState(() => _pressed = false),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.md),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            IgnorePointer(
                              child: _AnimatedCheckmark(
                                value: widget.task.isCompleted,
                              ),
                            ),
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: Opacity(
                                opacity: 0.01,
                                child: Checkbox(
                                  value: widget.task.isCompleted,
                                  semanticLabel: completionLabel,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  onChanged: (value) {
                                    if (value == null) return;
                                    widget.onToggleCompleted?.call(value);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedOpacity(
                              duration: AppMotion.duration,
                              opacity: widget.task.isCompleted ? 0.8 : 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.task.title,
                                    style: AppTypography.headlineLarge.copyWith(
                                      decoration: widget.task.isCompleted
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: widget.task.isCompleted
                                          ? context.appTextTertiary
                                          : context.appTextPrimary,
                                      height: 1.2,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (widget.task.description != null) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      widget.task.description!,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: widget.task.isCompleted
                                            ? context.appTextTertiary
                                            : context.appTextSecondary,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  if (showMeta) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    Wrap(
                                      spacing: AppSpacing.sm,
                                      runSpacing: AppSpacing.xs,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.sm,
                                            vertical: AppSpacing.xs,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _getPriorityColor()
                                                .withValues(alpha: 0.14),
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.full,
                                            ),
                                          ),
                                          child: Text(
                                            _getPriorityLabel(),
                                            style: AppTypography.labelSmall
                                                .copyWith(
                                                  color: context.appTextPrimary,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                        Text(
                                          _getPriorityExplanation(),
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: context.appTextSecondary,
                                              ),
                                        ),
                                        if (showCategory)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.sm,
                                              vertical: AppSpacing.xs,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  context.appSurfaceSecondary,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadius.full,
                                                  ),
                                            ),
                                            child: Text(
                                              widget.categoryName!,
                                              style: AppTypography.labelSmall
                                                  .copyWith(
                                                    color: context
                                                        .appTextSecondary,
                                                  ),
                                            ),
                                          ),
                                        if (showRepeat)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.sm,
                                              vertical: AppSpacing.xs,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  context.appPrimaryContainer,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadius.full,
                                                  ),
                                            ),
                                            child: Text(
                                              _repeatLabel(),
                                              style: AppTypography.labelSmall
                                                  .copyWith(
                                                    color: context.appPrimary,
                                                  ),
                                            ),
                                          ),
                                        if (dueDate != null)
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.calendar_today,
                                                size: 14,
                                                color: isDue
                                                    ? context.appError
                                                    : context.appTextSecondary,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.xs,
                                              ),
                                              Text(
                                                dueDate,
                                                style: AppTypography.labelSmall
                                                    .copyWith(
                                                      color: isDue
                                                          ? context.appError
                                                          : context
                                                                .appTextSecondary,
                                                    ),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.md),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIconActionButton(
                              icon: widget.task.archived
                                  ? Icons.unarchive_outlined
                                  : Icons.archive_outlined,
                              label: archiveLabel,
                              onPressed: widget.onToggleArchived == null
                                  ? null
                                  : () => widget.onToggleArchived!(
                                      !widget.task.archived,
                                    ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            AppIconActionButton(
                              icon: Icons.close,
                              label: strings.taskDeleteNamed(widget.task.title),
                              onPressed: widget.onDelete,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedCheckmark extends StatelessWidget {
  const _AnimatedCheckmark({required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final motionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.duration,
    );
    final shortMotionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.shortDuration,
    );
    final motionCurve = AppMotion.resolvedCurve(context, AppMotion.curve);
    final checkColor = Theme.of(context).colorScheme.onPrimary;

    return AnimatedContainer(
      duration: motionDuration,
      curve: motionCurve,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: value ? context.appPrimary : Colors.transparent,
        border: Border.all(
          color: value ? context.appPrimary : context.appTextSecondary,
          width: 1.8,
        ),
      ),
      child: AnimatedScale(
        duration: shortMotionDuration,
        scale: value ? 1 : 0,
        curve: motionCurve,
        child: Icon(Icons.check, size: 14, color: checkColor),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.icon,
    required this.label,
    required this.color,
    required this.alignment,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final isLeft = alignment == Alignment.centerLeft;
    return Container(
      padding: EdgeInsets.only(
        left: isLeft ? AppSpacing.lg : 0,
        right: isLeft ? 0 : AppSpacing.lg,
      ),
      alignment: alignment,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.sm),
          Text(label, style: AppTypography.labelLarge.copyWith(color: color)),
        ],
      ),
    );
  }
}
