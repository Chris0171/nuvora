import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

String _goalLabel(AppLocalizations strings, UserGoal goal) => switch (goal) {
  UserGoal.organizeTasks => strings.onboardingGoalOrganizeTasks,
  UserGoal.improveProductivity => strings.onboardingGoalProductivity,
  UserGoal.buildOrganizationHabits => strings.onboardingGoalHabits,
  UserGoal.manageReminders => strings.onboardingGoalReminders,
  UserGoal.organizeWorkOrStudy => strings.onboardingGoalWorkStudy,
  UserGoal.overviewActivities => strings.onboardingGoalOverview,
  UserGoal.other => strings.onboardingGoalOther,
};

class UserGoalPicker extends ConsumerStatefulWidget {
  const UserGoalPicker({super.key});

  @override
  ConsumerState<UserGoalPicker> createState() => _UserGoalPickerState();
}

class _UserGoalPickerState extends ConsumerState<UserGoalPicker> {
  String? _draft;
  bool _descriptionTooLong = false;

  Future<void> _save(UserGoalSelection? goal) async {
    try {
      await ref.read(settingsControllerProvider.notifier).updateUserGoal(goal);
      if (mounted) setState(() => _draft = null);
    } catch (error) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.onboardingGoalSaveError,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final settings = ref.watch(userSettingsProvider);
    final current = settings.valueOrNull;
    if (current == null) {
      if (settings.hasError) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.onboardingGoalLoadError),
            TextButton(
              onPressed: () => ref.invalidate(userSettingsProvider),
              child: Text(strings.calendarTryAgain),
            ),
          ],
        );
      }
      return LinearProgressIndicator(
        semanticsLabel: strings.onboardingGoalLoading,
      );
    }
    final selected = current.userGoal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.onboardingGoalTitle, style: AppTypography.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(strings.onboardingGoalOptional, style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: UserGoal.values.map((goal) {
            final isSelected = selected?.goal == goal;
            return ChoiceChip(
              key: ValueKey('user-goal-${goal.name}'),
              label: Text(_goalLabel(strings, goal)),
              selected: isSelected,
              onSelected: settings.isLoading
                  ? null
                  : (_) {
                      setState(() {
                        _draft = null;
                        _descriptionTooLong = false;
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
              labelText: strings.onboardingGoalDescription,
              errorText: _descriptionTooLong
                  ? strings.onboardingGoalTooLong(
                      UserGoalSelection.maxDescriptionLength,
                    )
                  : null,
            ),
            onChanged: (value) => setState(() {
              _draft = value;
              _descriptionTooLong = false;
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
                          _descriptionTooLong = true;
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
              child: Text(strings.onboardingGoalSaveDescription),
            ),
          ),
        ],
      ],
    );
  }
}
