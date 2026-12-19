import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';

String _goalLabel(UserGoal goal) => switch (goal) {
  UserGoal.organizeTasks => 'Organize my tasks',
  UserGoal.improveProductivity => 'Improve my productivity',
  UserGoal.buildOrganizationHabits => 'Build organization habits',
  UserGoal.manageReminders => 'Manage my reminders',
  UserGoal.organizeWorkOrStudy => 'Organize work or study',
  UserGoal.overviewActivities => 'See an overview of my activities',
  UserGoal.other => 'Other',
};

class UserGoalPicker extends ConsumerStatefulWidget {
  const UserGoalPicker({super.key});

  @override
  ConsumerState<UserGoalPicker> createState() => _UserGoalPickerState();
}

class _UserGoalPickerState extends ConsumerState<UserGoalPicker> {
  String? _draft;
  String? _validationError;

  Future<void> _save(UserGoalSelection? goal) async {
    try {
      await ref.read(settingsControllerProvider.notifier).updateUserGoal(goal);
      if (mounted) setState(() => _draft = null);
    } catch (error) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Could not save your goal.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(userSettingsProvider);
    final current = settings.valueOrNull;
    if (current == null) {
      if (settings.hasError) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Could not load your goal.'),
            TextButton(
              onPressed: () => ref.invalidate(userSettingsProvider),
              child: const Text('Try again'),
            ),
          ],
        );
      }
      return const LinearProgressIndicator(semanticsLabel: 'Loading goal');
    }
    final selected = current.userGoal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your goal', style: AppTypography.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Optional. Choose what you would like to achieve.',
          style: AppTypography.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: UserGoal.values.map((goal) {
            final isSelected = selected?.goal == goal;
            return ChoiceChip(
              key: ValueKey('user-goal-${goal.name}'),
              label: Text(_goalLabel(goal)),
              selected: isSelected,
              onSelected: settings.isLoading
                  ? null
                  : (_) {
                      setState(() {
                        _draft = null;
                        _validationError = null;
                      });
                      _save(isSelected ? null : UserGoalSelection(goal: goal));
                    },
            );
          }).toList(),
        ),
        if (selected?.goal == UserGoal.other) ...[
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: ValueKey('custom-goal-${selected?.customDescription}'),
            initialValue: selected?.customDescription ?? '',
            enabled: !settings.isLoading,
            maxLength: UserGoalSelection.maxDescriptionLength,
            maxLengthEnforcement: MaxLengthEnforcement.none,
            buildCounter:
                (
                  context, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) {
                  final length = (_draft ?? selected?.customDescription ?? '')
                      .runes
                      .length;
                  return Text(
                    '$length/${UserGoalSelection.maxDescriptionLength}',
                  );
                },
            decoration: InputDecoration(
              labelText: 'Describe your goal (optional)',
              errorText: _validationError,
            ),
            onChanged: (value) => setState(() {
              _draft = value;
              _validationError = null;
            }),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: settings.isLoading
                  ? null
                  : () {
                      final description =
                          _draft ?? selected?.customDescription ?? '';
                      if (description.trim().runes.length >
                          UserGoalSelection.maxDescriptionLength) {
                        setState(() {
                          _validationError = 'Use at most 120 characters.';
                        });
                        return;
                      }
                      _save(
                        UserGoalSelection(
                          goal: UserGoal.other,
                          customDescription: description,
                        ),
                      );
                    },
              child: const Text('Save goal description'),
            ),
          ),
        ],
      ],
    );
  }
}
