import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_feedback.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/notes/domain/entities/note.dart';
import 'package:nuvora/features/settings/application/data_export_provider.dart';
import 'package:nuvora/features/settings/application/data_export_share_service.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/application/backup_file_picker.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_orchestrator.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/presentation/widgets/appearance_preference_pickers.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/domain/entities/task.dart';
import 'package:nuvora/features/tasks/domain/services/task_metrics_calculator.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:nuvora/services/permission_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    final horizontalPadding = AppResponsive.pagePadding(context);
    final maxWidth = AppResponsive.maxContentWidth(context);
    final titleScale = AppResponsive.titleScale(context);

    final tasks = ref
        .watch(tasksProvider)
        .maybeWhen(data: (items) => items, orElse: () => <Task>[]);
    final notes = ref
        .watch(notesProvider)
        .maybeWhen(data: (items) => items, orElse: () => <Note>[]);
    final completionRate = const TaskMetricsCalculator()
        .calculateCompletionRate(tasks);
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
                    AppLocalizations.of(context)!.settingsTitle,
                    style: AppTypography.displayLarge.copyWith(
                      fontSize:
                          AppTypography.displayLarge.fontSize! * titleScale,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    strings.settingsIntro,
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
                      strings.settingsWorkspaceProfile,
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
    final strings = AppLocalizations.of(context)!;
    return Column(
      children: [
        _SettingsGroup(
          title: strings.appearanceTitle,
          subtitle: strings.appearanceSubtitle,
          items: const [],
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AccentColorPicker(),
              SizedBox(height: AppSpacing.lg),
              ThemePreferencePicker(),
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
          title: strings.settingsAbout,
          subtitle: strings.settingsAboutDescription,
          items: [
            _SettingsItemData(
              strings.settingsVersion,
              Icons.info_outline,
              trailingText: '1.0.0',
              enabled: false,
            ),
            _SettingsItemData(
              strings.settingsLicense,
              Icons.gavel_outlined,
              trailingText: strings.settingsPlaceholder,
              enabled: false,
            ),
            _SettingsItemData(
              strings.settingsDeveloper,
              Icons.code_outlined,
              trailingText: 'Nuvora Studio',
              enabled: false,
            ),
            _SettingsItemData(
              strings.homeCompleted,
              Icons.task_alt,
              trailingText: '${tasksManaged - pendingTasks}',
              enabled: false,
            ),
            _SettingsItemData(
              strings.taskPending,
              Icons.pending_actions_outlined,
              trailingText: '$pendingTasks',
              enabled: false,
            ),
            _SettingsItemData(
              strings.navigationNotes,
              Icons.note_alt_outlined,
              trailingText: '$notesStored',
              enabled: false,
            ),
            _SettingsItemData(
              strings.settingsFocus,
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
  bool _isRestoring = false;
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
      final strings = AppLocalizations.of(context)!;
      final message = switch (outcome) {
        DataExportShareOutcome.opened => strings.settingsExportReady,
        DataExportShareOutcome.dismissed => strings.settingsExportCanceled,
        DataExportShareOutcome.unsupported => strings.settingsExportUnsupported,
      };
      AppFeedback.showSnackBar(context, message);
    } catch (error, stackTrace) {
      _logger.error('Could not export user data', error, stackTrace);
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.settingsExportError,
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _restoreData() async {
    setState(() => _isRestoring = true);
    try {
      final source = await ref.read(backupFilePickerProvider)();
      if (!mounted || source == null) return;
      final validation = const BackupValidator().validate(source);
      final document = validation.document;
      if (document == null || document.version != 2) {
        if (validation.error != null) {
          _logger.error('Backup validation failed', validation.error!);
        }
        final strings = AppLocalizations.of(context)!;
        final message = document?.version == 1
            ? strings.settingsRestoreVersion
            : strings.settingsBackupInvalid(validation.error?.path ?? r'$');
        AppFeedback.showSnackBar(context, message);
        return;
      }
      final metadata = document.toMap()['metadata'] as Map<String, dynamic>;
      final counts = metadata['recordCounts'] as Map<String, dynamic>;
      final exported = DateTime.parse(
        metadata['exportedAt'] as String,
      ).toLocal();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.settingsRestoreTitle),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(AppLocalizations.of(context)!.settingsRestoreWarning),
                const SizedBox(height: 12),
                Text(
                  AppLocalizations.of(context)!.settingsBackupExported(
                    DateFormat.yMMMd(
                      Localizations.localeOf(context).toString(),
                    ).add_jm().format(exported),
                  ),
                ),
                for (final name in BackupDatasetName.values)
                  Text(
                    AppLocalizations.of(context)!.settingsBackupCount(
                      _datasetLabel(AppLocalizations.of(context)!, name),
                      counts[name.name] as int,
                    ),
                  ),
                const SizedBox(height: 12),
                Text(AppLocalizations.of(context)!.settingsRestoreDetails),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              key: const ValueKey('settings-confirm-restore'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(AppLocalizations.of(context)!.settingsReplaceData),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final restore = ref.read(restoreBackupProvider);
      await restore(source);
    } catch (error, stackTrace) {
      _logger.error('Could not read backup', error, stackTrace);
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.settingsBackupReadError,
        );
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  String _datasetLabel(AppLocalizations strings, BackupDatasetName name) =>
      switch (name) {
        BackupDatasetName.tasks => strings.settingsDatasetTasks,
        BackupDatasetName.categories => strings.settingsDatasetCategories,
        BackupDatasetName.notes => strings.settingsDatasetNotes,
        BackupDatasetName.reminders => strings.settingsDatasetReminders,
        BackupDatasetName.settings => strings.settingsDatasetSettings,
        BackupDatasetName.analytics => strings.settingsDatasetAnalytics,
      };

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _SettingsGroup(
      title: strings.settingsDataManagement,
      subtitle: strings.settingsDataDescription,
      items: const [],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            key: const ValueKey('settings-export-data'),
            onPressed: _isExporting || _isRestoring ? null : _exportData,
            icon: _isExporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            label: Text(
              _isExporting
                  ? strings.settingsExportPreparing
                  : strings.settingsExport,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: const ValueKey('settings-restore-data'),
            onPressed: _isExporting || _isRestoring ? null : _restoreData,
            icon: _isRestoring
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file_outlined),
            label: Text(
              _isRestoring
                  ? strings.settingsRestorePreparing
                  : strings.settingsRestore,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedPreferencesSection extends ConsumerWidget {
  const _SavedPreferencesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(userSettingsProvider);
    final strings = AppLocalizations.of(context)!;
    return settings.when(
      data: (value) => _SettingsGroup(
        title: strings.settingsSavedPreferences,
        subtitle: strings.settingsSavedPreferencesDescription,
        items: [
          _SettingsItemData(
            strings.appearanceThemePreference,
            Icons.dark_mode_outlined,
            trailingText: themePreferenceLabel(strings, value.themePreference),
            enabled: false,
          ),
          _SettingsItemData(
            strings.appearanceAccent,
            Icons.palette_outlined,
            trailingText: accentColorLabel(strings, value.accentColor),
            enabled: false,
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.language, style: AppTypography.bodyMedium),
            DropdownButton<String>(
              key: const ValueKey('settings-language'),
              value: value.language == 'es' || value.language == 'en'
                  ? value.language
                  : null,
              hint: Text(strings.unsupportedLanguage(value.language)),
              isExpanded: true,
              items: [
                DropdownMenuItem(value: 'es', child: Text(strings.spanish)),
                DropdownMenuItem(value: 'en', child: Text(strings.english)),
              ],
              onChanged: settings.isLoading
                  ? null
                  : (language) async {
                      if (language == null || language == value.language) {
                        return;
                      }
                      try {
                        await ref
                            .read(userSettingsProvider.notifier)
                            .updateSettings(language: language);
                      } catch (error, stack) {
                        const AppLogger(
                          'Settings',
                        ).error('Could not save language', error, stack);
                        if (context.mounted) {
                          ref.invalidate(userSettingsProvider);
                          AppFeedback.showSnackBar(
                            context,
                            strings.languageSaveError,
                          );
                        }
                      }
                    },
            ),
            Text(
              strings.languageTranslationNote,
              style: AppTypography.bodySmall.copyWith(
                color: context.appTextSecondary,
              ),
            ),
          ],
        ),
      ),
      loading: () => _SettingsGroup(
        title: strings.settingsSavedPreferences,
        subtitle: strings.settingsPreferencesLoading,
        items: [
          _SettingsItemData(
            strings.settingsPreferences,
            Icons.settings_outlined,
            trailingText: strings.settingsLoading,
            enabled: false,
          ),
        ],
      ),
      error: (error, stackTrace) => Column(
        children: [
          _SettingsGroup(
            title: strings.settingsSavedPreferences,
            subtitle: strings.settingsPreferencesError,
            items: const [],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => ref.invalidate(userSettingsProvider),
              icon: const Icon(Icons.refresh),
              label: Text(strings.retry),
            ),
          ),
        ],
      ),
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
          title: Text(
            AppLocalizations.of(context)!.settingsPermissionPromptTitle,
          ),
          content: Text(
            AppLocalizations.of(context)!.settingsPermissionPromptBody,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppLocalizations.of(context)!.settingsNotNow),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                AppLocalizations.of(context)!.settingsEnableNotifications,
              ),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
      final status = await ref.read(permissionServiceProvider).request();
      if (!mounted) return;
      ref.invalidate(notificationPermissionProvider);
      if (status == NotificationPermissionStatus.granted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.settingsPermissionGrantedMessage,
        );
      } else if (status == NotificationPermissionStatus.permanentlyDenied) {
        await _showSettingsDialog();
      } else {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.settingsPermissionDeniedMessage,
        );
      }
    } catch (_) {
      if (mounted) {
        ref.invalidate(notificationPermissionProvider);
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.settingsPermissionRequestError,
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
        title: Text(
          AppLocalizations.of(context)!.settingsPermissionBlockedTitle,
        ),
        content: Text(
          AppLocalizations.of(context)!.settingsPermissionBlockedBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.settingsMaybeLater),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              AppLocalizations.of(context)!.settingsOpenDeviceSettings,
            ),
          ),
        ],
      ),
    );
    if (open != true || !mounted) return;
    try {
      final opened = await ref.read(permissionServiceProvider).openSettings();
      if (!opened && mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.settingsOpenDeviceSettingsError,
        );
      }
    } catch (_) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.settingsOpenDeviceSettingsError,
        );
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
          AppLocalizations.of(context)!.settingsNotificationSaveError,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final permission = ref.watch(notificationPermissionProvider);
    final settings = ref.watch(userSettingsProvider);
    final strings = AppLocalizations.of(context)!;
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
          Text(
            strings.settingsNotifications,
            style: AppTypography.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            strings.settingsNotificationsDescription,
            style: AppTypography.bodySmall.copyWith(
              color: context.appTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          settings.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, stack) =>
                Text(strings.settingsNotificationsLoadError),
            data: (value) => Material(
              color: Colors.transparent,
              child: SwitchListTile.adaptive(
                key: const ValueKey('settings-notifications-enabled'),
                contentPadding: EdgeInsets.zero,
                title: Text(strings.settingsNotificationsInApp),
                subtitle: Text(
                  value.notificationsEnabled
                      ? strings.settingsNotificationsAllowed
                      : strings.settingsNotificationsPaused,
                ),
                value: value.notificationsEnabled,
                onChanged: settings.isLoading ? null : _setNotificationsEnabled,
              ),
            ),
          ),
          const Divider(),
          Text(strings.settingsPermission, style: AppTypography.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          permission.when(
            loading: () => Text(strings.settingsPermissionChecking),
            error: (error, stack) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.settingsPermissionCheckError),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(notificationPermissionProvider),
                  child: Text(strings.retry),
                ),
              ],
            ),
            data: (status) {
              final label = switch (status) {
                NotificationPermissionStatus.granted =>
                  strings.settingsPermissionGranted,
                NotificationPermissionStatus.denied =>
                  strings.settingsPermissionDenied,
                NotificationPermissionStatus.permanentlyDenied =>
                  strings.settingsPermissionBlocked,
                NotificationPermissionStatus.notDetermined =>
                  strings.settingsPermissionNotRequested,
                NotificationPermissionStatus.unknown =>
                  strings.settingsPermissionUnknown,
                NotificationPermissionStatus.restricted =>
                  strings.settingsPermissionRestricted,
                NotificationPermissionStatus.unsupported =>
                  strings.settingsPermissionUnsupported,
              };
              final action = switch (status) {
                NotificationPermissionStatus.notDetermined =>
                  strings.settingsPermissionEnable,
                NotificationPermissionStatus.denied ||
                NotificationPermissionStatus.unknown =>
                  strings.settingsPermissionRequest,
                NotificationPermissionStatus.permanentlyDenied =>
                  strings.settingsOpenDeviceSettings,
                _ => null,
              };
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTypography.bodyMedium),
                  if (status == NotificationPermissionStatus.restricted)
                    Text(strings.settingsNotificationsRestricted),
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
                      child: Text(strings.settingsOpenDeviceSettings),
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
    final strings = AppLocalizations.of(context)!;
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
                Text(
                  strings.settingsProfileName,
                  style: AppTypography.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.settingsProfileDescription,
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
              if (item.enabled)
                Icon(Icons.chevron_right, color: context.appTextTertiary),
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
    final strings = AppLocalizations.of(context)!;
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
            strings.settingsProDescription,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            strings.settingsProInsights,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            strings.settingsProStatistics,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            strings.settingsProPlanning,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            strings.settingsProCloud,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            strings.settingsProAssistant,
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
