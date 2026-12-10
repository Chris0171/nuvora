import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/core/productivity/productivity_analyzer.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/settings/application/data_export_provider.dart';
import 'package:nuvora/features/settings/application/data_export_share_service.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/services/permission_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final horizontalPadding = AppResponsive.pagePadding(context);
    final maxWidth = AppResponsive.maxContentWidth(context);
    final titleScale = AppResponsive.titleScale(context);

    final tasks = ref
        .watch(tasksProvider)
        .maybeWhen(data: (items) => items, orElse: () => <Task>[]);
    final notes = ref
        .watch(notesProvider)
        .maybeWhen(data: (items) => items, orElse: () => <Note>[]);
    final completionRate = ProductivityAnalyzer.calculateCompletionRate(tasks);
    final completionPercentage = (completionRate * 100).round();
    final pendingTasks = tasks.where((task) => !task.isCompleted).length;

    return Scaffold(
      body: SafeArea(
        child: FadeSlideIn(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSpacing.lg,
                  horizontalPadding,
                  100,
                ),
                children: [
                  Text(
                    'Settings',
                    style: AppTypography.displayLarge.copyWith(
                      fontSize:
                          AppTypography.displayLarge.fontSize! * titleScale,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Calm, polished controls for how Nuvora feels every day.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: context.appTextSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(color: context.appBorder),
                    ),
                    child: Text(
                      'Workspace profile',
                      style: AppTypography.labelSmall.copyWith(
                        color: context.appTextSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _ProfileCard(),
                  const SizedBox(height: AppSpacing.lg),
                  _SettingsContent(
                    tasksManaged: tasks.length,
                    notesStored: notes.length,
                    completionPercentage: completionPercentage,
                    pendingTasks: pendingTasks,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({
    required this.tasksManaged,
    required this.notesStored,
    required this.completionPercentage,
    required this.pendingTasks,
  });

  final int tasksManaged;
  final int notesStored;
  final int completionPercentage;
  final int pendingTasks;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SettingsGroup(
          title: 'Appearance',
          subtitle: 'Choose a theme and accent color for Nuvora.',
          items: const [],
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AccentColorPicker(),
              SizedBox(height: AppSpacing.lg),
              _ThemePreferencePicker(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _SavedPreferencesSection(),
        const SizedBox(height: AppSpacing.lg),
        const _NotificationPermissionSection(),
        const SizedBox(height: AppSpacing.lg),
        const _DataManagementSection(),
        const SizedBox(height: AppSpacing.lg),
        _SettingsGroup(
          title: 'About',
          subtitle: 'Product details and placeholders for public information.',
          items: [
            const _SettingsItemData(
              'Version',
              Icons.info_outline,
              trailingText: '1.0.0',
              enabled: false,
            ),
            const _SettingsItemData(
              'License',
              Icons.gavel_outlined,
              trailingText: 'Placeholder',
              enabled: false,
            ),
            const _SettingsItemData(
              'Developer',
              Icons.code_outlined,
              trailingText: 'Nuvora Studio',
              enabled: false,
            ),
            _SettingsItemData(
              'Completed',
              Icons.task_alt,
              trailingText: '${tasksManaged - pendingTasks}',
              enabled: false,
            ),
            _SettingsItemData(
              'Pending',
              Icons.pending_actions_outlined,
              trailingText: '$pendingTasks',
              enabled: false,
            ),
            _SettingsItemData(
              'Notes',
              Icons.note_alt_outlined,
              trailingText: '$notesStored',
              enabled: false,
            ),
            _SettingsItemData(
              'Focus',
              Icons.bar_chart_outlined,
              trailingText: '$completionPercentage%',
              enabled: false,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const _NuvoraProCard(),
      ],
    );
  }
}

class _DataManagementSection extends ConsumerStatefulWidget {
  const _DataManagementSection();

  @override
  ConsumerState<_DataManagementSection> createState() =>
      _DataManagementSectionState();
}

class _DataManagementSectionState
    extends ConsumerState<_DataManagementSection> {
  bool _isExporting = false;
  final _logger = const AppLogger('Settings');

  Future<void> _exportData() async {
    final renderObject = context.findRenderObject();
    final sharePositionOrigin = renderObject is RenderBox
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : null;
    setState(() => _isExporting = true);
    try {
      final export = await ref.read(dataExportServiceProvider).createExport();
      final outcome = await ref
          .read(dataExportShareServiceProvider)
          .share(export, sharePositionOrigin: sharePositionOrigin);

      if (!mounted) return;
      final message = switch (outcome) {
        DataExportShareOutcome.opened =>
          'Export is ready. Choose where to save or share it.',
        DataExportShareOutcome.dismissed =>
          'Export canceled. Your data was not changed.',
        DataExportShareOutcome.unsupported =>
          'Sharing files is not supported on this platform.',
      };
      AppFeedback.showSnackBar(context, message);
    } catch (error, stackTrace) {
      _logger.error('Could not export user data', error, stackTrace);
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Could not export your data. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsGroup(
      title: 'Data Management',
      subtitle:
          'Export tasks, categories, notes, reminders, and preferences as JSON. Includes archived and soft-deleted items.',
      items: const [],
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          key: const ValueKey('settings-export-data'),
          onPressed: _isExporting ? null : _exportData,
          icon: _isExporting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_outlined),
          label: Text(_isExporting ? 'Preparing export...' : 'Export data'),
        ),
      ),
    );
  }
}

class _SavedPreferencesSection extends ConsumerWidget {
  const _SavedPreferencesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(userSettingsProvider);
    return settings.when(
      data: (value) => _SettingsGroup(
        title: 'Saved preferences',
        subtitle: 'Stored on this device. Appearance can be changed above.',
        items: [
          _SettingsItemData(
            'Theme preference',
            Icons.dark_mode_outlined,
            trailingText: _themePreferenceLabel(value.themePreference),
            enabled: false,
          ),
          _SettingsItemData(
            'Accent color',
            Icons.palette_outlined,
            trailingText: _accentColorLabel(value.accentColor),
            enabled: false,
          ),
          _SettingsItemData(
            'Language',
            Icons.language_outlined,
            trailingText: value.language,
            enabled: false,
          ),
        ],
      ),
      loading: () => _SettingsGroup(
        title: 'Saved preferences',
        subtitle: 'Loading preferences from this device.',
        items: const [
          _SettingsItemData(
            'Preferences',
            Icons.settings_outlined,
            trailingText: 'Loading',
            enabled: false,
          ),
        ],
      ),
      error: (error, stackTrace) => Column(
        children: [
          const _SettingsGroup(
            title: 'Saved preferences',
            subtitle: 'Could not load preferences from this device.',
            items: [],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => ref.invalidate(userSettingsProvider),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ),
        ],
      ),
    );
  }
}

String _themePreferenceLabel(ThemePreference preference) =>
    switch (preference) {
      ThemePreference.system => 'System',
      ThemePreference.light => 'Light',
      ThemePreference.dark => 'Dark',
    };

String _accentColorLabel(AccentColorPreference preference) =>
    switch (preference) {
      AccentColorPreference.indigo => 'Indigo',
      AccentColorPreference.blue => 'Blue',
      AccentColorPreference.teal => 'Teal',
      AccentColorPreference.violet => 'Violet',
      AccentColorPreference.rose => 'Rose',
    };

class _AccentColorPicker extends ConsumerWidget {
  const _AccentColorPicker();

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
            error: (error, stackTrace) => const Text(
              'Accent color is unavailable. Retry loading preferences below.',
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
                label: Text(_accentColorLabel(preference)),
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

class _ThemePreferencePicker extends ConsumerWidget {
  const _ThemePreferencePicker();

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
            error: (error, stackTrace) => const Text(
              'Theme preference is unavailable. Retry loading preferences below.',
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

class _NotificationPermissionSection extends ConsumerStatefulWidget {
  const _NotificationPermissionSection();

  @override
  ConsumerState<_NotificationPermissionSection> createState() =>
      _NotificationPermissionSectionState();
}

class _NotificationPermissionSectionState
    extends ConsumerState<_NotificationPermissionSection>
    with WidgetsBindingObserver {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(notificationPermissionProvider);
    }
  }

  Future<void> _requestPermission() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Never miss an important reminder'),
          content: const Text(
            'Allow Nuvora to send notifications so you can stay on top of your tasks and reminders.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Not now'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Enable notifications'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
      final status = await ref.read(permissionServiceProvider).request();
      if (!mounted) return;
      ref.invalidate(notificationPermissionProvider);
      if (status == NotificationPermissionStatus.granted) {
        AppFeedback.showSnackBar(context, 'Device permission granted.');
      } else if (status == NotificationPermissionStatus.permanentlyDenied) {
        await _showSettingsDialog();
      } else {
        AppFeedback.showSnackBar(
          context,
          'Device permission not granted. You can try again later.',
        );
      }
    } catch (_) {
      if (mounted) {
        ref.invalidate(notificationPermissionProvider);
        AppFeedback.showSnackBar(
          context,
          'Could not request notification permission. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showSettingsDialog() async {
    final open = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Device notifications are blocked'),
        content: const Text(
          'You can enable notifications from your device settings to receive your reminders.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Maybe later'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Open settings'),
          ),
        ],
      ),
    );
    if (open != true || !mounted) return;
    try {
      final opened = await ref.read(permissionServiceProvider).openSettings();
      if (!opened && mounted) {
        AppFeedback.showSnackBar(context, 'Could not open device settings.');
      }
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Could not open device settings.');
      }
    }
  }

  Future<void> _openSettings() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _showSettingsDialog();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setNotificationsEnabled(bool enabled) async {
    try {
      await ref
          .read(settingsControllerProvider.notifier)
          .updateSettings(notificationsEnabled: enabled);
    } catch (error) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Could not update notification preference.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final permission = ref.watch(notificationPermissionProvider);
    final settings = ref.watch(userSettingsProvider);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: context.appBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Notifications', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Control Nuvora notifications separately from device permissions.',
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          settings.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, stack) =>
                const Text('Could not load notification preferences.'),
            data: (value) => Material(
              color: Colors.transparent,
              child: SwitchListTile.adaptive(
                key: const ValueKey('settings-notifications-enabled'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Notifications in Nuvora'),
                subtitle: Text(
                  value.notificationsEnabled
                      ? 'Scheduled reminders are allowed.'
                      : 'Scheduled reminders are paused.',
                ),
                value: value.notificationsEnabled,
                onChanged: settings.isLoading ? null : _setNotificationsEnabled,
              ),
            ),
          ),
          const Divider(),
          const Text('Device permission', style: AppTypography.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          permission.when(
            loading: () => const Text('Checking permission...'),
            error: (error, stack) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Could not check notification permission.'),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(notificationPermissionProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
            data: (status) {
              final label = switch (status) {
                NotificationPermissionStatus.granted => 'Granted',
                NotificationPermissionStatus.denied => 'Denied',
                NotificationPermissionStatus.permanentlyDenied => 'Blocked',
                NotificationPermissionStatus.notDetermined => 'Not requested',
                NotificationPermissionStatus.unknown => 'Unknown',
                NotificationPermissionStatus.restricted => 'Restricted',
                NotificationPermissionStatus.unsupported =>
                  'Unavailable on this device',
              };
              final action = switch (status) {
                NotificationPermissionStatus.notDetermined => 'Enable',
                NotificationPermissionStatus.denied ||
                NotificationPermissionStatus.unknown => 'Request permission',
                NotificationPermissionStatus.permanentlyDenied =>
                  'Open settings',
                _ => null,
              };
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTypography.bodyMedium),
                  if (status == NotificationPermissionStatus.restricted)
                    const Text('Notifications are restricted by your device.'),
                  if (action != null)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : status ==
                                NotificationPermissionStatus.permanentlyDenied
                          ? _openSettings
                          : _requestPermission,
                      child: Text(action),
                    ),
                  if (status == NotificationPermissionStatus.unknown)
                    TextButton(
                      onPressed: _busy ? null : _openSettings,
                      child: const Text('Open settings'),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: context.appBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: context.appSurfaceSecondary,
            child: Icon(Icons.person, color: context.appPrimary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nuvora User', style: AppTypography.headlineMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Focused on clarity, planning, and steady progress.',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.title,
    required this.items,
    this.subtitle,
    this.child,
  });

  final String title;
  final List<_SettingsItemData> items;
  final String? subtitle;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: context.appBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.headlineSmall),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle!,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ...items.map((item) => _SettingsRow(item: item)),
          if (child != null) ...[const SizedBox(height: AppSpacing.md), child!],
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.item});

  final _SettingsItemData item;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < AppResponsive.compactSettingsWidth;
        final trailing = item.trailingText == null
            ? null
            : Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: context.appSurfaceSecondary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  item.trailingText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              );

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: item.enabled
                      ? context.appPrimaryContainer.withValues(alpha: 0.35)
                      : context.appSurfaceSecondary,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  item.icon,
                  size: 18,
                  color: item.enabled
                      ? context.appPrimary
                      : context.appTextSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: compact && trailing != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label(context),
                          const SizedBox(height: AppSpacing.xs),
                          Align(
                            alignment: Alignment.centerRight,
                            child: trailing,
                          ),
                        ],
                      )
                    : _label(context),
              ),
              if (!compact && trailing != null) ...[
                trailing,
                const SizedBox(width: AppSpacing.sm),
              ],
              Icon(
                Icons.chevron_right,
                color: item.enabled
                    ? context.appTextTertiary
                    : context.appDisabled,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _label(BuildContext context) {
    return Text(
      item.label,
      style: AppTypography.bodyMedium.copyWith(
        color: item.enabled ? context.appTextPrimary : context.appTextSecondary,
      ),
    );
  }
}

class _NuvoraProCard extends StatelessWidget {
  const _NuvoraProCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: const LinearGradient(
          colors: [Color(0xFF111827), Color(0xFF374151)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nuvora Pro',
            style: AppTypography.headlineLarge.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Premium planning tools designed for deeper clarity and momentum.',
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Advanced Insights',
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Unlimited Statistics',
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Smart Planning',
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cloud Sync',
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'AI Assistant',
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsItemData {
  const _SettingsItemData(
    this.label,
    this.icon, {
    this.trailingText,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final String? trailingText;
  final bool enabled;
}
