import 'package:flutter/material.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/tasks/presentation/screens/create_task_screen.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class FirstTaskScreen extends StatefulWidget {
  const FirstTaskScreen({
    super.key,
    required this.onFinish,
    this.onCreate,
    this.taskExists,
    this.initialTaskCreated = false,
  });

  final Future<void> Function() onFinish;
  final Future<void> Function(Task task)? onCreate;
  final Future<bool> Function()? taskExists;
  final bool initialTaskCreated;

  @override
  State<FirstTaskScreen> createState() => _FirstTaskScreenState();
}

class _FirstTaskScreenState extends State<FirstTaskScreen> {
  bool _busy = false;

  Future<void> _finish() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onFinish();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createTask() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (widget.taskExists != null && await widget.taskExists!()) {
        if (mounted) await widget.onFinish();
        return;
      }
      if (!mounted) return;
      final created = await Navigator.of(context).push<bool>(
        AppPageRoute<bool>(
          builder: (_) => CreateTaskScreen(onCreate: widget.onCreate),
        ),
      );
      if (!mounted || created != true) return;
      await widget.onFinish();
    } catch (error, stack) {
      const AppLogger(
        'FirstTask',
      ).error('Could not recover the onboarding task', error, stack);
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.onboardingTaskRecoveryError,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: AppResponsiveFormScrollView(
          child: Padding(
            padding: EdgeInsets.all(AppResponsive.pagePadding(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.xl),
                Icon(
                  Icons.task_alt_outlined,
                  size: 48,
                  color: context.appPrimary,
                  semanticLabel: strings.navigationTasks,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  strings.onboardingFirstTaskTitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.displaySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.onboardingFirstTaskDescription,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _createTask,
                  icon: Icon(
                    widget.initialTaskCreated
                        ? Icons.arrow_forward
                        : Icons.add_task,
                  ),
                  label: Text(
                    widget.initialTaskCreated
                        ? strings.onboardingContinue
                        : strings.onboardingCreateFirstTask,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _busy ? null : _finish,
                  child: Text(strings.onboardingSkipForNow),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
