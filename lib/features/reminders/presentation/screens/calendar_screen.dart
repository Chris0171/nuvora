import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/widgets/destructive_confirmation.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/notes/presentation/screens/create_note_screen.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/reminders/domain/entities/reminder.dart';
import 'package:nuvora/features/reminders/presentation/screens/create_reminder_screen.dart';
import 'package:nuvora/features/reminders/presentation/widgets/reminder_item.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_detail_screen.dart';

class RemindersScreen extends ConsumerWidget {
	const RemindersScreen({super.key});

	@override
	Widget build(BuildContext context, WidgetRef ref) {
		final horizontalPadding = AppResponsive.pagePadding(context);
		final maxWidth = AppResponsive.maxContentWidth(context);
		final titleScale = AppResponsive.titleScale(context);
		final motionDuration = AppMotion.resolvedDuration(context, AppMotion.duration);
		final motionCurve = AppMotion.resolvedCurve(context, AppMotion.curve);

		final remindersAsync = ref.watch(remindersProvider);
		final reminderCount = remindersAsync.maybeWhen(
			data: (items) => items.length,
			orElse: () => null,
		);

		final bodyContent = remindersAsync.when(
			data: (reminders) {
				if (reminders.isEmpty) {
					return const AppEmptyState(
						key: ValueKey('reminders-empty'),
						icon: Icons.notifications_none_outlined,
						title: 'No reminders yet',
						detail: 'No reminders scheduled',
						description: 'Reminders will alert you when tasks or notes need attention.',
					);
				}

				final activeReminders = reminders.where((r) => r.isActive).toList();
				final inactiveReminders = reminders.where((r) => !r.isActive).toList();

				return ListView(
					key: ValueKey('reminders-data-${reminders.length}'),
					shrinkWrap: true,
					physics: const NeverScrollableScrollPhysics(),
					padding: EdgeInsets.symmetric(
						horizontal: horizontalPadding,
						vertical: AppSpacing.md,
					),
					children: [
						if (activeReminders.isNotEmpty) ...[
							_SectionHeader(
								title: 'Upcoming',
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
										onToggleActive: (value) => _toggleActive(context, ref, reminder, value),
										onDelete: () => _deleteReminder(context, ref, reminder.id),
										onTapRelatedItem: () => _openRelatedItem(context, ref, reminder),
									),
								),
							),
							const SizedBox(height: AppSpacing.lg),
						],
						if (inactiveReminders.isNotEmpty) ...[
							_SectionHeader(
								title: 'Inactive',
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
										onToggleActive: (value) => _toggleActive(context, ref, reminder, value),
										onDelete: () => _deleteReminder(context, ref, reminder.id),
										onTapRelatedItem: () => _openRelatedItem(context, ref, reminder),
									),
								),
							),
							const SizedBox(height: AppSpacing.md),
						],
					],
				);
			},
			loading: () => const _LoadingState(key: ValueKey('reminders-loading')),
			error: (error, _) => _ErrorState(
				key: const ValueKey('reminders-error'),
				error: error,
				onRetry: () => ref.invalidate(remindersProvider),
			),
		);

		return Scaffold(
			floatingActionButton: FloatingActionButton.extended(
				onPressed: () {
					Navigator.of(context).push(
						AppPageRoute(builder: (_) => const CreateReminderScreen()),
					);
				},
				icon: const Icon(Icons.add),
				label: const Text('Create'),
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
										preferredSize: const Size.fromHeight(100),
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
																		'Reminders',
																		style: AppTypography.displaySmall.copyWith(
																			fontSize: AppTypography.displaySmall.fontSize! * titleScale,
																		),
																	),
																	const SizedBox(height: AppSpacing.xs),
																	Text(
																		'Schedule and manage your time-sensitive alerts.',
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
																	borderRadius: BorderRadius.circular(AppRadius.full),
																),
																child: Text(
																	'$reminderCount total',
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

	Future<void> _toggleActive(BuildContext context, WidgetRef ref, Reminder reminder, bool isActive) async {
		try {
			HapticFeedback.selectionClick();
			await ref.read(reminderControllerProvider).setReminderActive(
				reminderId: reminder.id,
				isActive: isActive,
			);
			ref.invalidate(remindersProvider);
		} catch (_) {
			if (context.mounted) {
				AppFeedback.showSnackBar(context, 'Could not update reminder');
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

	Future<void> _openRelatedItem(BuildContext context, WidgetRef ref, Reminder reminder) async {
		if (reminder.relatedItemId == null) {
			AppFeedback.showSnackBar(context, 'No related item');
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
				Navigator.of(context).push(
					AppPageRoute(
						builder: (_) => TaskDetailScreen(task: task!),
					),
				);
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
					AppPageRoute(
						builder: (_) => CreateNoteScreen(initialNote: note),
					),
				);
				return;
			}
		} catch (_) {}

		if (context.mounted) {
			AppFeedback.showSnackBar(context, 'Related item not found');
		}
	}

	Future<void> _deleteReminder(BuildContext context, WidgetRef ref, String id) async {
		final confirmed = await showDestructiveConfirmation(
			context,
			title: 'Delete reminder?',
			message:
				'This reminder will be removed from your reminders. This action cannot be undone in the app.',
		);
		if (!confirmed || !context.mounted) return;
		try {
			HapticFeedback.mediumImpact();
			await ref.read(reminderControllerProvider).deleteReminder(id);
			ref.invalidate(remindersProvider);
		} catch (_) {
			if (context.mounted) {
				AppFeedback.showSnackBar(context, 'Could not delete reminder');
			}
		}
	}
}

typedef CalendarScreen = RemindersScreen;

class _LoadingState extends StatelessWidget {
	const _LoadingState({super.key});

	@override
	Widget build(BuildContext context) {
		return const AppLoadingState(label: 'Loading reminders...');
	}
}

class _ErrorState extends StatelessWidget {
	const _ErrorState({super.key, required this.error, this.onRetry});

	final Object error;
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
								color: AppColors.danger.withValues(alpha: 0.1),
								borderRadius: BorderRadius.circular(AppRadius.xl),
								border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
							),
							child: const Icon(
								Icons.error_outline,
								size: 40,
								color: AppColors.danger,
							),
						),
						const SizedBox(height: AppSpacing.lg),
						Text(
							'Error loading reminders',
							style: AppTypography.headlineMedium,
							textAlign: TextAlign.center,
						),
						const SizedBox(height: AppSpacing.md),
						Text(
							error.toString(),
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
								label: const Text('Retry'),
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
							'$count',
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
