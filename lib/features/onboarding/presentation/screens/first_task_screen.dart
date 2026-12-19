import 'package:flutter/material.dart';
import 'package:nuvora/core/navigation/app_page_route.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/tasks/presentation/screens/create_task_screen.dart';

class FirstTaskScreen extends StatefulWidget {
  const FirstTaskScreen({super.key, required this.onFinish});

  final Future<void> Function() onFinish;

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
      final created = await Navigator.of(context).push<bool>(
        AppPageRoute<bool>(builder: (_) => const CreateTaskScreen()),
      );
      if (!mounted || created != true) return;
      await widget.onFinish();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  semanticLabel: 'Tasks',
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Start with one task',
                  textAlign: TextAlign.center,
                  style: AppTypography.displaySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Welcome to Nuvora. Add one task to keep your next '
                  'step clear and easy to find.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _createTask,
                  icon: const Icon(Icons.add_task),
                  label: const Text('Create my first task'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _busy ? null : _finish,
                  child: const Text('Skip for now'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
