import 'package:flutter/material.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_icon_action_button.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';

class ReminderItem extends StatefulWidget {
  const ReminderItem({
    super.key,
    required this.reminder,
    this.onTap,
    this.onDelete,
    this.onToggleActive,
    this.onTapRelatedItem,
  });

  final Reminder reminder;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final ValueChanged<bool>? onToggleActive;
  final VoidCallback? onTapRelatedItem;

  @override
  State<ReminderItem> createState() => _ReminderItemState();
}

class _ReminderItemState extends State<ReminderItem> {
  bool _pressed = false;

  String _formatScheduledDate(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));
    final targetDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final timeStr = '$hour:$minute';

    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    if (targetDate == today) {
      return 'Today · $timeStr';
    } else if (targetDate == tomorrow) {
      return 'Tomorrow · $timeStr';
    } else if (targetDate == yesterday) {
      return 'Yesterday · $timeStr';
    } else if (dateTime.year == now.year) {
      return '${dateTime.day} ${months[dateTime.month - 1]} · $timeStr';
    } else {
      return '${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year} · $timeStr';
    }
  }

  String _typeLabel(ReminderType type) {
    switch (type) {
      case ReminderType.task:
        return 'TASK';
      case ReminderType.note:
        return 'NOTE';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheduledLabel = _formatScheduledDate(widget.reminder.scheduledAt);
    final motionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.duration,
    );
    final shortMotionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.shortDuration,
    );
    final motionCurve = AppMotion.resolvedCurve(context, AppMotion.curve);
    final isActive = widget.reminder.isActive;

    final toggleSemanticsLabel = isActive
        ? 'Deactivate reminder ${widget.reminder.title}'
        : 'Activate reminder ${widget.reminder.title}';
    final deleteLabel = 'Delete reminder ${widget.reminder.title}';

    return AnimatedScale(
      duration: shortMotionDuration,
      scale: _pressed ? 0.985 : 1,
      curve: motionCurve,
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
              color: isActive
                  ? context.appBorder
                  : context.appBorder.withValues(alpha: 0.6),
              width: 1,
            ),
          ),
          child: AnimatedContainer(
            duration: motionDuration,
            curve: motionCurve,
            decoration: BoxDecoration(
              color: isActive
                  ? context.appSurface
                  : context.appSurfaceSecondary,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  widget.reminder.title,
                                  style: AppTypography.headlineMedium.copyWith(
                                    height: 1.3,
                                    color: isActive
                                        ? context.appTextPrimary
                                        : context.appTextTertiary,
                                    decoration: isActive
                                        ? null
                                        : TextDecoration.lineThrough,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (widget.reminder.description != null &&
                              widget.reminder.description!
                                  .trim()
                                  .isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              widget.reminder.description!,
                              style: AppTypography.bodySmall.copyWith(
                                color: isActive
                                    ? context.appTextSecondary
                                    : context.appTextTertiary,
                                height: 1.4,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? context.appPrimaryContainer
                                      : context.appSurfaceSecondary,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.full,
                                  ),
                                  border: Border.all(
                                    color: isActive
                                        ? context.appPrimary.withValues(
                                            alpha: 0.2,
                                          )
                                        : context.appBorder,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.access_time,
                                      size: 13,
                                      color: isActive
                                          ? context.appPrimary
                                          : context.appTextSecondary,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      scheduledLabel,
                                      style: AppTypography.labelSmall.copyWith(
                                        color: isActive
                                            ? context.appPrimary
                                            : context.appTextSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: context.appSurfaceSecondary,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.full,
                                  ),
                                ),
                                child: Text(
                                  _typeLabel(widget.reminder.type),
                                  style: AppTypography.labelSmall.copyWith(
                                    color: context.appTextSecondary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              if (widget.reminder.relatedItemId != null)
                                Semantics(
                                  button: widget.onTapRelatedItem != null,
                                  enabled: widget.onTapRelatedItem != null,
                                  label: 'Open related item',
                                  onTap: widget.onTapRelatedItem,
                                  excludeSemantics: true,
                                  child: InkWell(
                                    onTap: widget.onTapRelatedItem,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.full,
                                    ),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.sm,
                                          vertical: AppSpacing.xs,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.warning.withValues(
                                            alpha: 0.15,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.full,
                                          ),
                                          border: Border.all(
                                            color: AppColors.warning.withValues(
                                              alpha: 0.3,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.link,
                                              size: 12,
                                              color: context.appWarning,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.xs,
                                            ),
                                            Text(
                                              'Related',
                                              style: AppTypography.labelSmall
                                                  .copyWith(
                                                    color: context.appWarning,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Semantics(
                          label: toggleSemanticsLabel,
                          child: Switch(
                            value: isActive,
                            activeThumbColor: context.appPrimary,
                            activeTrackColor: context.appPrimaryContainer,
                            onChanged: widget.onToggleActive,
                          ),
                        ),
                        AppIconActionButton(
                          icon: Icons.close,
                          label: deleteLabel,
                          onPressed: widget.onDelete,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
