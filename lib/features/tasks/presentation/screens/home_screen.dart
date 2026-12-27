import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/services/task_metrics_calculator.dart';
import 'package:nuvora/features/tasks/presentation/screens/create_task_screen.dart';
import 'package:nuvora/features/tasks/presentation/screens/task_list_screen.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    final horizontalPadding = AppResponsive.pagePadding(context);
    final maxWidth = AppResponsive.maxContentWidth(context);
    final titleScale = AppResponsive.titleScale(context);
    final headerHeight =
        MediaQuery.sizeOf(context).width < AppResponsive.smallScreenBreakpoint
        ? 162.0
        : 138.0;

    final List<Task> tasks = ref
        .watch(tasksProvider)
        .maybeWhen(data: (items) => items, orElse: () => const <Task>[]);
    final completion = const TaskMetricsCalculator().calculateCompletionRate(
      tasks,
    );
    final completed = tasks.where((task) => task.isCompleted).length;
    final pending = tasks.length - completed;
    final subtitle = tasks.isEmpty
        ? strings.taskOverviewEmpty
        : strings.taskOverviewCounts(pending, completed);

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
                  title: Text(strings.navigationTasks),
                  bottom: PreferredSize(
                    preferredSize: Size.fromHeight(headerHeight),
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
                          border: Border.all(color: context.appBorder),
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.notesToday,
                              style: AppTypography.labelLarge,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              strings.taskFocusPlan,
                              style: AppTypography.displaySmall.copyWith(
                                fontSize: 28 * titleScale,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              subtitle,
                              style: AppTypography.bodySmall.copyWith(
                                color: context.appTextSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.full,
                              ),
                              child: LinearProgressIndicator(
                                value: completion,
                                minHeight: 6,
                                backgroundColor: context.appSurfaceSecondary,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  context.appPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: TaskListScreen()),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: context.appSurface,
        foregroundColor: context.appTextPrimary,
        elevation: AppElevation.md,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: context.appBorder),
        ),
        onPressed: () async {
          await Navigator.of(
            context,
          ).push(AppPageRoute<void>(builder: (_) => const CreateTaskScreen()));
        },
        icon: Icon(Icons.add, color: context.appPrimary),
        label: Text(strings.taskNew),
      ),
    );
  }
}
