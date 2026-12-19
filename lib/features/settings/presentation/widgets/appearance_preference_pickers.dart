import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';

String themePreferenceLabel(ThemePreference preference) => switch (preference) {
  ThemePreference.system => 'System',
  ThemePreference.light => 'Light',
  ThemePreference.dark => 'Dark',
};

String accentColorLabel(AccentColorPreference preference) =>
    switch (preference) {
      AccentColorPreference.indigo => 'Indigo',
      AccentColorPreference.blue => 'Blue',
      AccentColorPreference.teal => 'Teal',
      AccentColorPreference.violet => 'Violet',
      AccentColorPreference.rose => 'Rose',
    };

class _PreferenceLoadError extends StatelessWidget {
  const _PreferenceLoadError({
    required this.message,
    required this.label,
    required this.onRetry,
  });

  final String message;
  final String label;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(message),
      TextButton(onPressed: onRetry, child: Text(label)),
    ],
  );
}

class AccentColorPicker extends ConsumerWidget {
  const AccentColorPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(userSettingsProvider);
    final current = settings.valueOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Accent color', style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        if (current == null)
          settings.when(
            data: (_) => const SizedBox.shrink(),
            loading: () => const LinearProgressIndicator(),
            error: (error, stackTrace) => _PreferenceLoadError(
              message: 'Accent color is unavailable.',
              label: 'Retry accent color',
              onRetry: () => ref.invalidate(userSettingsProvider),
            ),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: AccentColorPreference.values.map((preference) {
              return ChoiceChip(
                key: ValueKey('settings-accent-color-${preference.name}'),
                avatar: CircleAvatar(
                  radius: 8,
                  backgroundColor: Color(preference.seedColorValue),
                ),
                label: Text(accentColorLabel(preference)),
                selected: current.accentColor == preference,
                onSelected: settings.isLoading
                    ? null
                    : (selected) async {
                        if (!selected) return;
                        try {
                          await ref
                              .read(settingsControllerProvider.notifier)
                              .updateSettings(accentColor: preference);
                        } catch (error) {
                          if (context.mounted) {
                            AppFeedback.showSnackBar(
                              context,
                              'Could not save accent color.',
                            );
                          }
                        }
                      },
              );
            }).toList(),
          ),
      ],
    );
  }
}

class ThemePreferencePicker extends ConsumerWidget {
  const ThemePreferencePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(userSettingsProvider);
    final current = settings.valueOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Theme', style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        if (current == null)
          settings.when(
            data: (_) => const SizedBox.shrink(),
            loading: () => const LinearProgressIndicator(),
            error: (error, stackTrace) => _PreferenceLoadError(
              message: 'Theme preference is unavailable.',
              label: 'Retry theme',
              onRetry: () => ref.invalidate(userSettingsProvider),
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemePreference>(
              key: const ValueKey('settings-theme-preference'),
              segments: const [
                ButtonSegment(
                  value: ThemePreference.system,
                  label: Text('System'),
                ),
                ButtonSegment(
                  value: ThemePreference.light,
                  label: Text('Light'),
                ),
                ButtonSegment(value: ThemePreference.dark, label: Text('Dark')),
              ],
              selected: {current.themePreference},
              onSelectionChanged: settings.isLoading
                  ? null
                  : (selection) async {
                      try {
                        await ref
                            .read(settingsControllerProvider.notifier)
                            .updateSettings(themePreference: selection.single);
                      } catch (error) {
                        if (context.mounted) {
                          AppFeedback.showSnackBar(
                            context,
                            'Could not save theme preference.',
                          );
                        }
                      }
                    },
            ),
          ),
      ],
    );
  }
}
