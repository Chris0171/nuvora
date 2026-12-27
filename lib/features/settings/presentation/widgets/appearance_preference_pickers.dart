import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

String themePreferenceLabel(
  AppLocalizations strings,
  ThemePreference preference,
) => switch (preference) {
  ThemePreference.system => strings.appearanceThemeSystem,
  ThemePreference.light => strings.appearanceThemeLight,
  ThemePreference.dark => strings.appearanceThemeDark,
};

String accentColorLabel(
  AppLocalizations strings,
  AccentColorPreference preference,
) => switch (preference) {
  AccentColorPreference.indigo => strings.appearanceAccentIndigo,
  AccentColorPreference.blue => strings.appearanceAccentBlue,
  AccentColorPreference.teal => strings.appearanceAccentTeal,
  AccentColorPreference.violet => strings.appearanceAccentViolet,
  AccentColorPreference.rose => strings.appearanceAccentRose,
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
    final strings = AppLocalizations.of(context)!;
    final settings = ref.watch(userSettingsProvider);
    final current = settings.valueOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.appearanceAccent, style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        if (current == null)
          settings.when(
            data: (_) => const SizedBox.shrink(),
            loading: () => const LinearProgressIndicator(),
            error: (error, stackTrace) => _PreferenceLoadError(
              message: strings.appearanceAccentUnavailable,
              label: strings.appearanceAccentRetry,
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
                label: Text(accentColorLabel(strings, preference)),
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
                              AppLocalizations.of(
                                context,
                              )!.appearanceAccentSaveError,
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
    final strings = AppLocalizations.of(context)!;
    final settings = ref.watch(userSettingsProvider);
    final current = settings.valueOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.appearanceTheme, style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        if (current == null)
          settings.when(
            data: (_) => const SizedBox.shrink(),
            loading: () => const LinearProgressIndicator(),
            error: (error, stackTrace) => _PreferenceLoadError(
              message: strings.appearanceThemeUnavailable,
              label: strings.appearanceThemeRetry,
              onRetry: () => ref.invalidate(userSettingsProvider),
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemePreference>(
              key: const ValueKey('settings-theme-preference'),
              segments: [
                ButtonSegment(
                  value: ThemePreference.system,
                  label: Text(strings.appearanceThemeSystem),
                ),
                ButtonSegment(
                  value: ThemePreference.light,
                  label: Text(strings.appearanceThemeLight),
                ),
                ButtonSegment(
                  value: ThemePreference.dark,
                  label: Text(strings.appearanceThemeDark),
                ),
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
                            AppLocalizations.of(
                              context,
                            )!.appearanceThemeSaveError,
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
