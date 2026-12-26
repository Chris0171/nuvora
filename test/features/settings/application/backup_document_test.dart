import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';

Map<String, dynamic> fixture() => {
  'format': 'nuvora-data-export',
  'formatVersion': 2,
  'metadata': {
    'appVersion': '1.2.3+4',
    'backupId': 'backup-1',
    'exportedAt': '2025-03-30T01:30:00.000Z',
    'schemaVersions': {
      'tasks': 3,
      'categories': 1,
      'notes': 2,
      'reminders': 4,
      'settings': 8,
      'analytics': 1,
    },
    'recordCounts': {
      'tasks': 1,
      'categories': 1,
      'notes': 1,
      'reminders': 1,
      'settings': 1,
      'analytics': 1,
    },
  },
  'data': {
    'tasks': [
      {
        'id': 't1',
        'title': 'Task',
        'description': null,
        'createdAt': '2025-03-30T00:30:00.000Z',
        'updatedAt': '2025-03-30T01:30:00.000Z',
        'dueDate': null,
        'isCompleted': false,
        'priority': 'high',
        'categoryId': 'c1',
        'repeatType': 'weekly',
        'archived': true,
        'deletedAt': '2025-10-26T01:30:00.000Z',
      },
    ],
    'categories': [
      {'id': 'c1', 'name': 'Work'},
    ],
    'notes': [
      {
        'id': 'n1',
        'title': 'Note',
        'content': 'Content',
        'createdAt': '2025-03-30T00:30:00.000Z',
        'updatedAt': '2025-03-30T01:30:00.000Z',
        'isPinned': true,
        'archived': true,
        'deletedAt': null,
      },
    ],
    'reminders': [
      {
        'id': 'r1',
        'title': 'Reminder',
        'description': null,
        'scheduledAt': '2025-03-30T01:30:00.000Z',
        'timeZone': 'Europe/Madrid',
        'relatedItemId': 't1',
        'type': 'task',
        'isActive': false,
        'createdAt': '2025-03-30T00:30:00.000Z',
        'updatedAt': '2025-03-30T01:30:00.000Z',
        'archived': false,
        'deletedAt': null,
      },
    ],
    'settings': {
      'themePreference': 'system',
      'accentColor': 'blue',
      'notificationsEnabled': true,
      'language': 'es',
      'hasCompletedOnboarding': false,
      'primaryGoal': null,
      'customGoal': null,
      'firstWeekStartDate': '2025-03-30',
      'dismissedFirstWeekSuggestions': 0,
      'onboardingStage': 'taskReview',
      'onboardingWelcomePage': 2,
      'onboardingTaskId': 'reserved-not-yet-created',
      'onboardingReminderId': null,
    },
    'analytics': [
      {
        'id': '2025-03-30',
        'periodDate': '2025-03-30',
        'capturedAt': '2025-03-30T01:30:00.000Z',
        'metricsSchemaVersion': 2,
        'totalTasks': 2,
        'completedTasks': 1,
        'pendingTasks': 1,
        'completionRate': 0.5,
        'productivityScore': 50,
        'completedThisWeek': 1,
        'createdNotesThisWeek': 1,
        'weeklyProductivity': 50,
        'totalNotes': 1,
        'totalReminders': 1,
        'activeReminders': 1,
        'inactiveReminders': 0,
      },
    ],
  },
};

Map<String, dynamic> v1Fixture() {
  final value = fixture();
  value['formatVersion'] = 1;
  final metadata = value['metadata'] as Map<String, dynamic>;
  metadata.remove('backupId');
  metadata.remove('recordCounts');
  (metadata['schemaVersions'] as Map).remove('analytics');
  final data = value['data'] as Map<String, dynamic>;
  data.remove('analytics');
  final settings = data['settings'] as Map;
  for (final key in [
    'onboardingStage',
    'onboardingWelcomePage',
    'onboardingTaskId',
    'onboardingReminderId',
  ]) {
    settings.remove(key);
  }
  return value;
}

void main() {
  const validator = BackupValidator();
  BackupValidationResult check(Map<String, dynamic> data) =>
      validator.validate(jsonEncode(data));

  test('v2 round trip preserves every dataset and civil date across DST', () {
    final input = fixture();
    final result = check(input);
    expect(result.status, BackupStatus.validV2);
    expect(result.document!.toMap(), input);
    expect(
      result.document!
          .dataset(BackupDatasetName.analytics)!
          .records
          .single['id'],
      '2025-03-30',
    );
    expect(
      result.document!.dataset(BackupDatasetName.settings)!.schemaVersion,
      8,
    );
    expect(
      validator.validate(result.document!.toJson()).document!.toMap(),
      input,
    );
    expect(result.document!.analyticsAbsent, false);
    expect(result.document!.onboardingProgressAbsent, false);
    expect(result.document!.notificationMappingsAbsent, isTrue);
  });

  test(
    'validates optional notification mappings without breaking older v2',
    () {
      final input = fixture();
      final data = input['data'] as Map<String, dynamic>;
      data['notificationMappings'] = <String, dynamic>{
        'reminders': [
          {'reminderId': 'r1', 'notificationId': 1000000000},
        ],
        'occurrences': [
          {
            'reminderId': 'r1',
            'occurrenceAtMillis': 1743298200000,
            'notificationId': 1000000001,
          },
        ],
      };
      final result = check(input);
      expect(result.status, BackupStatus.validV2);
      expect(result.document!.notificationMappingsAbsent, isFalse);
      expect(result.document!.toMap(), input);

      final mappings = data['notificationMappings'] as Map<String, dynamic>;
      (mappings['occurrences'] as List).add({
        'reminderId': 'r1',
        'occurrenceAtMillis': 1743298200000,
        'notificationId': 1000000002,
      });
      expect(check(input).status, BackupStatus.corrupt);
      (mappings['occurrences'] as List).removeLast();
      (mappings['reminders'] as List).add({
        'reminderId': 'r2',
        'notificationId': 1000000000,
      });
      expect(check(input).status, BackupStatus.corrupt);
      (mappings['reminders'] as List).removeLast();
      mappings.remove('occurrences');
      expect(check(input).status, BackupStatus.incomplete);
      mappings['occurrences'] = 'not a list';
      expect(check(input).status, BackupStatus.corrupt);
      mappings['occurrences'] = <Object>[];
      mappings['reminders'] = <Object>[];
      expect(check(input).status, BackupStatus.validV2);
      expect(check(input).document!.notificationMappingsAbsent, isFalse);

      final oldVersion = v1Fixture();
      (oldVersion['data'] as Map<String, dynamic>)['notificationMappings'] =
          mappings;
      expect(check(oldVersion).status, BackupStatus.incompatible);
    },
  );

  test('rejects a notification ID shared by both mapping tables', () {
    final input = fixture();
    final data = input['data'] as Map<String, dynamic>;
    data['notificationMappings'] = {
      'reminders': [
        {'reminderId': 'r1', 'notificationId': 1000000000},
      ],
      'occurrences': [
        {
          'reminderId': 'r1',
          'occurrenceAtMillis': 1743298200000,
          'notificationId': 1000000000,
        },
      ],
    };

    expect(check(input).status, BackupStatus.corrupt);
  });

  test('v1 retains missing data and exposes restoration policy', () {
    final input = v1Fixture();
    final result = check(input);
    expect(result.status, BackupStatus.validV1);
    expect(result.document!.toMap(), input);
    expect(result.document!.analyticsAbsent, true);
    expect(result.document!.dataset(BackupDatasetName.analytics), isNull);
    expect(result.document!.onboardingProgressAbsent, true);
    expect(result.document!.clearsAnalyticsOnRestore, true);
    expect(result.document!.requiresOnboardingDecision, true);
    expect(
      (result.document!.toMap()['data'] as Map).containsKey('analytics'),
      false,
    );
  });

  test('classifies invalid versions, syntax, fields and dataset schemas', () {
    expect(validator.validate('{').status, BackupStatus.corrupt);
    final version = fixture()..['formatVersion'] = 3;
    expect(check(version).status, BackupStatus.unknownVersion);
    final format = fixture()..['format'] = 'other';
    expect(check(format).status, BackupStatus.incompatible);
    final missing = fixture();
    (missing['data'] as Map).remove('analytics');
    final missingResult = check(missing);
    expect(missingResult.status, BackupStatus.incomplete);
    expect(missingResult.error!.path, r'$.data.analytics');
    final schema = fixture();
    (schema['metadata']['schemaVersions'] as Map)['notes'] = 99;
    expect(check(schema).status, BackupStatus.incompatible);
    final wrongType = fixture();
    wrongType['data']['notes'] = 'not a list';
    expect(check(wrongType).status, BackupStatus.corrupt);
    final legacy = v1Fixture();
    (legacy['data']['settings'] as Map).remove('language');
    expect(check(legacy).status, BackupStatus.incomplete);
    final corruptLegacy = v1Fixture();
    corruptLegacy['data']['tasks'][0]['archived'] = 'false';
    expect(check(corruptLegacy).status, BackupStatus.corrupt);
  });

  test('checks duplicate IDs, references, enums and counts', () {
    final duplicates = fixture();
    (duplicates['data']['tasks'] as List).add(duplicates['data']['tasks'][0]);
    duplicates['metadata']['recordCounts']['tasks'] = 2;
    expect(check(duplicates).error!.path, r'$.data.tasks[1].id');
    final reference = fixture();
    reference['data']['tasks'][0]['categoryId'] = 'missing';
    expect(check(reference).status, BackupStatus.incompatible);
    final reminder = fixture();
    reminder['data']['reminders'][0]['relatedItemId'] = 'n1';
    expect(check(reminder).status, BackupStatus.validV2);
    reminder['data']['reminders'][0]['relatedItemId'] = 'missing';
    expect(check(reminder).status, BackupStatus.incompatible);
    final badEnum = fixture();
    badEnum['data']['tasks'][0]['repeatType'] = 'unknown';
    expect(check(badEnum).status, BackupStatus.incompatible);
    final count = fixture();
    count['metadata']['recordCounts']['analytics'] = 0;
    expect(check(count).error!.path, r'$.metadata.recordCounts.analytics');
  });

  test('validates timestamps, civil dates and snapshot invariants', () {
    final civil = fixture();
    civil['data']['settings']['firstWeekStartDate'] = '2025-02-30';
    expect(check(civil).status, BackupStatus.corrupt);
    final timestamp = fixture();
    timestamp['data']['tasks'][0]['createdAt'] = '2025-03-30T25:30:00Z';
    expect(check(timestamp).status, BackupStatus.corrupt);
    final offsetExport = fixture();
    offsetExport['metadata']['exportedAt'] = '2025-03-30T03:30:00+02:00';
    expect(check(offsetExport).error!.path, r'$.metadata.exportedAt');
    final localTimestamp = fixture();
    localTimestamp['data']['tasks'][0]['createdAt'] = '2025-03-30T01:30:00';
    expect(check(localTimestamp).status, BackupStatus.corrupt);
    final snapshot = fixture();
    snapshot['data']['analytics'][0]['pendingTasks'] = 5;
    expect(check(snapshot).status, BackupStatus.corrupt);
  });

  test('distinguishes empty from absent and rejects oversized input', () {
    final empty = fixture();
    for (final name in [
      'tasks',
      'categories',
      'notes',
      'reminders',
      'analytics',
    ]) {
      empty['data'][name] = [];
      empty['metadata']['recordCounts'][name] = 0;
    }
    expect(check(empty).status, BackupStatus.validV2);
    expect(
      check(empty).document!.dataset(BackupDatasetName.analytics)!.records,
      isEmpty,
    );
    expect(
      validator.validate(' ' * (BackupValidator.maxBytes + 1)).status,
      BackupStatus.incompatible,
    );
    final tooMany = fixture();
    tooMany['data']['analytics'] = List<Object?>.filled(
      BackupValidator.maxRecordsPerDataset + 1,
      null,
    );
    expect(check(tooMany).error!.path, r'$.data.analytics');
  });
}
