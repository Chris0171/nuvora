import 'dart:convert';

import 'package:nuvora/core/constants/priority.dart';
import 'package:nuvora/core/constants/reminder_type.dart';
import 'package:nuvora/core/constants/repeat_type.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';

enum BackupStatus {
  validV1,
  validV2,
  unknownVersion,
  corrupt,
  incomplete,
  incompatible,
}

enum BackupDatasetName {
  tasks,
  categories,
  notes,
  reminders,
  settings,
  analytics,
}

class BackupValidationException implements Exception {
  const BackupValidationException(this.status, this.path, this.message);

  final BackupStatus status;
  final String path;
  final String message;

  @override
  String toString() => '$path: $message';
}

class BackupDocument {
  BackupDocument._(this._json, this.version);

  final String _json;
  final int version;

  bool get analyticsAbsent => version == 1;
  bool get onboardingProgressAbsent => version == 1;
  bool get requiresOnboardingDecision => version == 1;
  bool get clearsAnalyticsOnRestore => version == 1;
  bool get notificationMappingsAbsent =>
      !(toMap()['data'] as Map<String, dynamic>).containsKey(
        'notificationMappings',
      );

  String toJson() => _json;

  Map<String, dynamic> toMap() => jsonDecode(_json) as Map<String, dynamic>;

  BackupDataset? dataset(BackupDatasetName datasetName) {
    final name = datasetName.name;
    final root = toMap();
    final data = root['data'] as Map<String, dynamic>;
    if (!data.containsKey(name)) return null;
    final metadata = root['metadata'] as Map<String, dynamic>;
    final schemas = metadata['schemaVersions'] as Map<String, dynamic>;
    final schema = schemas[name] as int;
    final value = data[name];
    final records = name == 'settings' ? [value] : value as List;
    return BackupDataset._(
      name,
      schema,
      List.unmodifiable(
        records.map(
          (record) => Map<String, dynamic>.unmodifiable(record as Map),
        ),
      ),
    );
  }
}

class BackupDataset {
  const BackupDataset._(this.name, this.schemaVersion, this.records);

  final String name;
  final int schemaVersion;
  final List<Map<String, dynamic>> records;
}

class BackupValidationResult {
  const BackupValidationResult(this.status, {this.document, this.error});

  final BackupStatus status;
  final BackupDocument? document;
  final BackupValidationException? error;
}

class BackupValidator {
  const BackupValidator();

  static const maxBytes = 20 * 1024 * 1024;
  static const maxRecordsPerDataset = 100000;
  static const _versions = {
    'tasks': 3,
    'categories': 1,
    'notes': 2,
    'reminders': 4,
    'settings': 8,
    'analytics': 1,
  };

  BackupValidationResult validate(String source) {
    try {
      if (source.length > maxBytes || utf8.encode(source).length > maxBytes) {
        throw const BackupValidationException(
          BackupStatus.incompatible,
          r'$',
          'Backup exceeds the size limit',
        );
      }
      final Object? decoded;
      try {
        decoded = jsonDecode(source);
      } on FormatException catch (error) {
        throw BackupValidationException(
          BackupStatus.corrupt,
          r'$',
          error.message,
        );
      }
      final root = _object(decoded, r'$');
      if (_string(root, 'format', r'$') != 'nuvora-data-export') {
        _fail(BackupStatus.incompatible, r'$.format', 'Unrecognized format');
      }
      final version = _integer(root, 'formatVersion', r'$');
      if (version != 1 && version != 2) {
        _fail(
          BackupStatus.unknownVersion,
          r'$.formatVersion',
          'Unsupported backup version',
        );
      }
      final metadata = _object(
        _required(root, 'metadata', r'$'),
        r'$.metadata',
      );
      _nonempty(metadata, 'appVersion', r'$.metadata');
      _timestamp(metadata, 'exportedAt', r'$.metadata');
      if (!(_string(metadata, 'exportedAt', r'$.metadata')).endsWith('Z')) {
        _fail(
          BackupStatus.corrupt,
          r'$.metadata.exportedAt',
          'Export time must be UTC',
        );
      }
      if (version == 2) _nonempty(metadata, 'backupId', r'$.metadata');
      final data = _object(_required(root, 'data', r'$'), r'$.data');
      if (version == 1 && data.containsKey('analytics')) {
        _fail(
          BackupStatus.incompatible,
          r'$.data.analytics',
          'Analytics is not part of version 1',
        );
      }
      final schemas = _object(
        _required(metadata, 'schemaVersions', r'$.metadata'),
        r'$.metadata.schemaVersions',
      );
      final counts = version == 2
          ? _object(
              _required(metadata, 'recordCounts', r'$.metadata'),
              r'$.metadata.recordCounts',
            )
          : null;
      final datasets = version == 1
          ? _versions.keys.where((name) => name != 'analytics')
          : _versions.keys;
      for (final name in datasets) {
        final schema = _integer(schemas, name, r'$.metadata.schemaVersions');
        if (schema < 1 || schema > _versions[name]!) {
          _fail(
            BackupStatus.incompatible,
            '\$.metadata.schemaVersions.$name',
            'Unsupported schema version $schema',
          );
        }
        final raw = _required(data, name, r'$.data');
        final int count;
        if (name == 'settings') {
          _object(raw, '\$.data.$name');
          count = 1;
        } else {
          if (raw is! List) {
            _fail(BackupStatus.corrupt, '\$.data.$name', 'Expected an array');
          }
          count = raw.length;
          if (count > maxRecordsPerDataset) {
            _fail(
              BackupStatus.incompatible,
              '\$.data.$name',
              'Too many records',
            );
          }
        }
        if (counts != null &&
            _integer(counts, name, r'$.metadata.recordCounts') != count) {
          _fail(
            BackupStatus.corrupt,
            '\$.metadata.recordCounts.$name',
            'Record count does not match',
          );
        }
      }
      final tasks = _records(data, 'tasks', _task);
      final categories = _records(data, 'categories', _category);
      final notes = _records(data, 'notes', _note);
      final reminders = _records(data, 'reminders', _reminder);
      _settings(_object(data['settings'], r'$.data.settings'), version);
      if (version == 2) _records(data, 'analytics', _snapshot);
      if (data.containsKey('notificationMappings')) {
        if (version != 2) {
          _fail(
            BackupStatus.incompatible,
            r'$.data.notificationMappings',
            'Notification mappings require version 2',
          );
        }
        _notificationMappings(data['notificationMappings']);
      }

      final categoryIds = categories.map((item) => item['id']).toSet();
      final categoryNames = <String>{};
      for (var i = 0; i < categories.length; i++) {
        final name = categories[i]['name'] as String;
        final folded = String.fromCharCodes(
          name.codeUnits.map(
            (code) => code >= 65 && code <= 90 ? code + 32 : code,
          ),
        );
        if (!categoryNames.add(folded)) {
          _fail(
            BackupStatus.incompatible,
            '\$.data.categories[$i].name',
            'Duplicate category name',
          );
        }
      }
      final taskIds = tasks.map((item) => item['id']).toSet();
      final noteIds = notes.map((item) => item['id']).toSet();
      for (var i = 0; i < tasks.length; i++) {
        final id = tasks[i]['categoryId'];
        if (id != null && !categoryIds.contains(id)) {
          _fail(
            BackupStatus.incompatible,
            '\$.data.tasks[$i].categoryId',
            'Category not found',
          );
        }
      }
      for (var i = 0; i < reminders.length; i++) {
        final item = reminders[i];
        final id = item['relatedItemId'];
        if (id != null && !taskIds.contains(id) && !noteIds.contains(id)) {
          _fail(
            BackupStatus.incompatible,
            '\$.data.reminders[$i].relatedItemId',
            'Related task or note not found',
          );
        }
      }
      final status = version == 1 ? BackupStatus.validV1 : BackupStatus.validV2;
      return BackupValidationResult(
        status,
        document: BackupDocument._(source, version),
      );
    } on BackupValidationException catch (error) {
      return BackupValidationResult(error.status, error: error);
    }
  }

  void _notificationMappings(Object? value) {
    const path = r'$.data.notificationMappings';
    final mappings = _object(value, path);
    final notificationIds = <int>{};
    for (final name in ['reminders', 'occurrences']) {
      final list = _required(mappings, name, path);
      if (list is! List) {
        _fail(BackupStatus.corrupt, '$path.$name', 'Expected an array');
      }
      if (list.length > maxRecordsPerDataset) {
        _fail(BackupStatus.incompatible, '$path.$name', 'Too many records');
      }
      final keys = <Object>{};
      for (var i = 0; i < list.length; i++) {
        final itemPath = '$path.$name[$i]';
        final item = _object(list[i], itemPath);
        final reminderId = _string(item, 'reminderId', itemPath);
        final key = name == 'occurrences'
            ? (reminderId, _integer(item, 'occurrenceAtMillis', itemPath))
            : reminderId;
        if (!keys.add(key)) {
          _fail(BackupStatus.corrupt, itemPath, 'Duplicate mapping');
        }
        if (!notificationIds.add(_integer(item, 'notificationId', itemPath))) {
          _fail(
            BackupStatus.corrupt,
            '$itemPath.notificationId',
            'Duplicate notification ID',
          );
        }
      }
    }
  }

  List<Map<String, dynamic>> _records(
    Map<String, dynamic> data,
    String name,
    void Function(Map<String, dynamic>, String) validateRecord,
  ) {
    final result = <Map<String, dynamic>>[];
    final ids = <String>{};
    final list = data[name] as List;
    for (var i = 0; i < list.length; i++) {
      final path = '\$.data.$name[$i]';
      final record = _object(list[i], path);
      validateRecord(record, path);
      final id = record['id'] as String;
      if (!ids.add(id)) _fail(BackupStatus.corrupt, '$path.id', 'Duplicate ID');
      result.add(record);
    }
    return result;
  }

  void _task(Map<String, dynamic> m, String p) {
    _nonempty(m, 'id', p);
    _string(m, 'title', p);
    _nullableString(m, 'description', p);
    _timestamp(m, 'createdAt', p);
    _timestamp(m, 'updatedAt', p);
    _timestamp(m, 'dueDate', p, nullable: true);
    _boolean(m, 'isCompleted', p);
    _enum(m, 'priority', p, Priority.values.map((e) => e.name));
    _nullableString(m, 'categoryId', p);
    _enum(m, 'repeatType', p, RepeatType.values.map((e) => e.name));
    _boolean(m, 'archived', p);
    _timestamp(m, 'deletedAt', p, nullable: true);
  }

  void _category(Map<String, dynamic> m, String p) {
    _nonempty(m, 'id', p);
    _string(m, 'name', p);
  }

  void _note(Map<String, dynamic> m, String p) {
    _nonempty(m, 'id', p);
    _string(m, 'title', p);
    _string(m, 'content', p);
    _timestamp(m, 'createdAt', p);
    _timestamp(m, 'updatedAt', p);
    _boolean(m, 'isPinned', p);
    _boolean(m, 'archived', p);
    _timestamp(m, 'deletedAt', p, nullable: true);
  }

  void _reminder(Map<String, dynamic> m, String p) {
    _nonempty(m, 'id', p);
    _string(m, 'title', p);
    _nullableString(m, 'description', p);
    _timestamp(m, 'scheduledAt', p);
    _nullableString(m, 'timeZone', p);
    _nullableString(m, 'relatedItemId', p);
    _enum(m, 'type', p, ReminderType.values.map((e) => e.name));
    _boolean(m, 'isActive', p);
    _timestamp(m, 'createdAt', p);
    _timestamp(m, 'updatedAt', p);
    _boolean(m, 'archived', p);
    _timestamp(m, 'deletedAt', p, nullable: true);
  }

  void _settings(Map<String, dynamic> m, int version) {
    const p = r'$.data.settings';
    if (version == 1 &&
        [
          'onboardingStage',
          'onboardingWelcomePage',
          'onboardingTaskId',
          'onboardingReminderId',
        ].any(m.containsKey)) {
      _fail(
        BackupStatus.incompatible,
        p,
        'Onboarding progress is not part of version 1',
      );
    }
    _enum(m, 'themePreference', p, ThemePreference.values.map((e) => e.name));
    _enum(m, 'accentColor', p, AccentColorPreference.values.map((e) => e.name));
    _boolean(m, 'notificationsEnabled', p);
    _nonempty(m, 'language', p);
    _boolean(m, 'hasCompletedOnboarding', p);
    final goal = _nullableString(m, 'primaryGoal', p);
    if (goal != null && !UserGoal.values.any((e) => e.name == goal)) {
      _fail(BackupStatus.incompatible, '$p.primaryGoal', 'Unknown goal');
    }
    final custom = _nullableString(m, 'customGoal', p);
    if (custom != null &&
        (goal != 'other' ||
            custom.trim() != custom ||
            custom.isEmpty ||
            custom.runes.length > UserGoalSelection.maxDescriptionLength)) {
      _fail(
        BackupStatus.incompatible,
        '$p.customGoal',
        'Invalid goal description',
      );
    }
    final date = _nullableString(m, 'firstWeekStartDate', p);
    if (date != null && !_civilDate(date)) {
      _fail(
        BackupStatus.corrupt,
        '$p.firstWeekStartDate',
        'Invalid civil date',
      );
    }
    if (_integer(m, 'dismissedFirstWeekSuggestions', p) < 0) {
      _fail(
        BackupStatus.corrupt,
        '$p.dismissedFirstWeekSuggestions',
        'Expected a nonnegative integer',
      );
    }
    if (version == 2) {
      _enum(m, 'onboardingStage', p, OnboardingStage.values.map((e) => e.name));
      final page = _integer(m, 'onboardingWelcomePage', p);
      if (page < 0 || page > 2) {
        _fail(
          BackupStatus.corrupt,
          '$p.onboardingWelcomePage',
          'Page out of range',
        );
      }
      for (final key in ['onboardingTaskId', 'onboardingReminderId']) {
        final id = _nullableString(m, key, p);
        if (id != null && id.isEmpty) {
          _fail(BackupStatus.corrupt, '$p.$key', 'ID is empty');
        }
      }
    }
  }

  void _snapshot(Map<String, dynamic> m, String p) {
    final id = _nonempty(m, 'id', p);
    final date = _string(m, 'periodDate', p);
    if (!_civilDate(date) || id != date) {
      _fail(
        BackupStatus.corrupt,
        '$p.periodDate',
        'Invalid snapshot period or ID',
      );
    }
    _timestamp(m, 'capturedAt', p);
    final metricsVersion = _integer(m, 'metricsSchemaVersion', p);
    if (metricsVersion < 1) {
      _fail(
        BackupStatus.corrupt,
        '$p.metricsSchemaVersion',
        'Invalid metrics version',
      );
    }
    if (metricsVersion > InsightsSnapshot.currentMetricsSchemaVersion) {
      _fail(
        BackupStatus.incompatible,
        '$p.metricsSchemaVersion',
        'Unsupported metrics version',
      );
    }
    for (final key in [
      'totalTasks',
      'completedTasks',
      'pendingTasks',
      'completedThisWeek',
      'createdNotesThisWeek',
      'totalNotes',
      'totalReminders',
      'activeReminders',
      'inactiveReminders',
    ]) {
      if (_integer(m, key, p) < 0) {
        _fail(
          BackupStatus.corrupt,
          '$p.$key',
          'Expected a nonnegative integer',
        );
      }
    }
    for (final key in ['productivityScore', 'weeklyProductivity']) {
      final value = _integer(m, key, p);
      if (value < 0 || value > 100) {
        _fail(BackupStatus.corrupt, '$p.$key', 'Score out of range');
      }
    }
    final rate = _required(m, 'completionRate', p);
    if (rate is! num || !rate.isFinite || rate < 0 || rate > 1) {
      _fail(BackupStatus.corrupt, '$p.completionRate', 'Rate out of range');
    }
    if ((m['completedTasks'] as int) + (m['pendingTasks'] as int) !=
            m['totalTasks'] ||
        (m['activeReminders'] as int) + (m['inactiveReminders'] as int) !=
            m['totalReminders']) {
      _fail(BackupStatus.corrupt, p, 'Snapshot totals do not match');
    }
  }

  static Map<String, dynamic> _object(Object? value, String path) {
    if (value is! Map<String, dynamic>) {
      _fail(BackupStatus.corrupt, path, 'Expected an object');
    }
    return value;
  }

  static Object? _required(Map<String, dynamic> m, String key, String path) {
    if (!m.containsKey(key)) {
      _fail(BackupStatus.incomplete, '$path.$key', 'Required field is absent');
    }
    return m[key];
  }

  static String _string(Map<String, dynamic> m, String key, String path) {
    final value = _required(m, key, path);
    if (value is! String) {
      _fail(BackupStatus.corrupt, '$path.$key', 'Expected a string');
    }
    return value;
  }

  static String _nonempty(Map<String, dynamic> m, String key, String path) {
    final value = _string(m, key, path);
    if (value.isEmpty) {
      _fail(BackupStatus.corrupt, '$path.$key', 'Expected a nonempty string');
    }
    return value;
  }

  static String? _nullableString(
    Map<String, dynamic> m,
    String key,
    String path,
  ) {
    final value = _required(m, key, path);
    if (value != null && value is! String) {
      _fail(BackupStatus.corrupt, '$path.$key', 'Expected a string or null');
    }
    return value as String?;
  }

  static int _integer(Map<String, dynamic> m, String key, String path) {
    final value = _required(m, key, path);
    if (value is! int) {
      _fail(BackupStatus.corrupt, '$path.$key', 'Expected an integer');
    }
    return value;
  }

  static void _boolean(Map<String, dynamic> m, String key, String path) {
    if (_required(m, key, path) is! bool) {
      _fail(BackupStatus.corrupt, '$path.$key', 'Expected a boolean');
    }
  }

  static void _enum(
    Map<String, dynamic> m,
    String key,
    String path,
    Iterable<String> values,
  ) {
    if (!values.contains(_string(m, key, path))) {
      _fail(BackupStatus.incompatible, '$path.$key', 'Unknown value');
    }
  }

  static bool _civilDate(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) return false;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime.utc(year, month, day);
    return date.year == year && date.month == month && date.day == day;
  }

  static void _timestamp(
    Map<String, dynamic> m,
    String key,
    String path, {
    bool nullable = false,
  }) {
    final value = nullable
        ? _nullableString(m, key, path)
        : _string(m, key, path);
    if (value == null) return;
    final match = RegExp(
      r'^(\d{4}-\d{2}-\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d{1,6})?(Z|[+-]\d{2}:\d{2})$',
    ).firstMatch(value);
    if (match == null ||
        !_civilDate(match[1]!) ||
        int.parse(match[2]!) > 23 ||
        int.parse(match[3]!) > 59 ||
        int.parse(match[4]!) > 59 ||
        DateTime.tryParse(value) == null) {
      _fail(BackupStatus.corrupt, '$path.$key', 'Invalid timestamp');
    }
    final zone = match[5]!;
    if (zone != 'Z' &&
        (int.parse(zone.substring(1, 3)) > 23 ||
            int.parse(zone.substring(4, 6)) > 59)) {
      _fail(BackupStatus.corrupt, '$path.$key', 'Invalid time zone offset');
    }
  }

  static Never _fail(BackupStatus status, String path, String message) =>
      throw BackupValidationException(status, path, message);
}
