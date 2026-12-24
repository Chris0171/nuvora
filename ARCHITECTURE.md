# Nuvora Architecture Guide

This document provides guidelines for developing new features following the established architectural patterns.

## Overview

Nuvora follows **Clean Architecture** with strict layer separation:

```
domain/          → Business logic, entities, repository contracts
data/            → Repository implementations, datasources, persistence
application/     → Controllers, Riverpod providers, business use cases
presentation/    → UI screens, widgets, state management bindings
```

---

## Onboarding state

The existing settings database stores `hasCompletedOnboarding`, defaulting to
false for new installations. Settings schema version 4 adds the column.
Version 7 marks installations upgrading directly from a pre-v4 Settings database
as complete, including databases without a saved preferences row. Settings from
versions 4–6 retain their existing flag: a false value cannot identify whether
the installation was migrated previously or onboarding is genuinely pending.
The settings controller serializes
updates and exposes loading and errors through `userSettingsProvider`.
Startup waits for settings; completing or skipping onboarding saves the flag
before opening the app. A failed read or write can be retried. Resetting the
flag through `updateSettings(hasCompletedOnboarding: false)` makes onboarding
pending again. Installations without a pre-v4 Settings database cannot be
identified as legacy by this migration. An invalid stored onboarding flag is a
settings read error, not evidence that onboarding is pending.

Settings schema version 5 stores an optional, user-declared primary goal and
an optional short description for "Other". It is not a productivity metric,
does not restrict functionality, and can influence the order of first-week
suggestions. The final welcome page offers the existing optional goal, theme and
accent controls, saving their selections through Settings. Skipping welcome
leaves the existing preferences unchanged. The custom goal description requires
its explicit save action. No calendar, reminder, or task defaults are inferred.

After the welcome, the first-task step opens the existing task creation form.
Saving a task or skipping it leads to the optional first-reminder step, which
uses the existing reminder form and can link an active task. Notification
permission is requested only after an explicit action; reminders can be saved
without permission. The existing scheduler checks permissions and Settings,
and reports reconciliation failures without deleting saved reminders.
Saving or skipping the reminder completes onboarding through Settings.
Cancelling either form leaves onboarding pending. If completion fails after
saving a reminder, the user can retry without creating another one.

Settings schema version 8 persists the onboarding step, welcome page and reserved
task and reminder IDs. An ID is saved before creating its entity in the separate
module database. On restart, the app checks the corresponding repository before
reusing an entity or continuing. Returning from the reminder step persists a
task-review stage in the existing stage column, distinguishing an intentional
return from an interrupted task save. Both entity reservations are retained.
Older app versions do not recognize this stage if the app is downgraded while
the user is reviewing the task.
Missing entities are not recreated automatically,
and read errors are shown rather than treated as a fresh installation. If an ID
belongs to a logically deleted entity, an explicit creation attempt reserves a
new ID before saving; the deleted entity is never restored or removed. Skipping
a step clears its reservation only when its entity is missing. Archived tasks
and inactive reminders are reused without changing their state. Unsaved form
drafts are not persisted.

Settings schema version 6 records a local calendar start date atomically with
onboarding completion and stores dismissed first-week suggestions. The seven
calendar dates beginning with completion are the first week, independent of
daylight-saving changes. Existing completed users without a start date are not
enrolled retroactively; resetting onboarding does not restart an existing week.
Native database restore preserves these values. The JSON export includes them,
but Nuvora currently has no JSON restore/import feature.

During that week Home uses existing tasks and reminders for current pending,
completed, due-today, and reminder counts. Distinct creation dates of surviving
tasks and reminders provide a lower bound on recorded activity days; missing
dates are unknown, not inactive. Opening the app and snapshot capture are not
activity. Completion dates are not available, so Home does not claim a task
was completed today. Suggestions are contextual, dismissible, and acknowledged
when opened; they do not modify tasks or reminders. Existing Insights snapshots
are point-in-time state and are not treated as an activity log.

---

## Data export and restoration

SQLite datasource operations share an isolate-local operation gate. An
exclusive maintenance lease waits for active operations and blocks newly
submitted datasource operations until released. The shared maintenance
coordinator requests this lease without a gate-level timeout: its own optional
timeout reports failure but keeps the original drain and gate in place.
Explicit recovery waits for that drain; after an operation failure an explicit
repair callback runs with the gate still held. The caller must repair any
inconsistent data before reporting success. Failed maintenance cannot be
released. Transactions are held for their complete
callback, including batches. Settings also holds the gate across its queued
read/modify/write operations.

The datasource connection is private. `withDatabase` supplies a scoped SQL
capability rather than a sqflite connection or transaction; outstanding SQL
and transactions drain before the scope ends, and later calls on escaped
capabilities fail. Datasources cannot select another gate or inject an
arbitrary database factory; the test factory override accepts only the FFI
singleton. A test-only fixture opens raw FFI connections for setup and inspection.

Maintenance uses `SqliteMaintenanceCoordinator.shared`: `enter`, `run`,
and `exit`. A `run` callback receives a temporary session that supplies scoped
SQL access only to datasource connections already open; it never opens or
closes a connection. Initialize every needed datasource before entering.
Normal datasource operations called from the maintenance context are rejected,
and sessions cannot be used from an unrelated asynchronous context. Pending
authorized SQL drains before the session expires. SQL errors,
including errors in started but unawaited SQL, leave maintenance failed.
Nested session database callbacks are rejected to avoid cross-connection
deadlocks; run separate callbacks sequentially and use the provided transaction
capability for transactional SQL. Maintenance scopes reject raw SQL, so
transaction control cannot bypass that capability; use the structured query,
insert, update, delete, batch, and transaction operations instead. These
capabilities assume trusted in-process callers, not hostile SQL fragments.

This gate is not an exclusive database lock: code that independently opens the
same SQLite file can bypass it. A source-level check guards the current
production code against direct factory use, but is not a security boundary
against arbitrary code or other isolates. Cross-datasource workflows, including
notification reconciliation and Analytics capture, are not tracked as single
operations. Therefore this infrastructure must not yet be used to close,
replace, or restore databases. A future restore must coordinate those
workflows, notification side effects, and recovery separately.

Recovery bootstrap remains blocked on exclusion across isolates and processes.
An isolate has its own `SqliteOperationGate.shared`, and an independently opened
connection can bypass the gate. On Android the notifications plugin can start
a separate Flutter engine; channels registered only by `MainActivity` do not
establish coordination for that engine. The current background notification
callback only logs, but this is not a general exclusion mechanism. Dart file
locks alone are also insufficient: their documented Linux and macOS semantics
are process-scoped, so isolates in one process can acquire the same lock.
Any future recovery capability must fail closed until all normal SQLite access
is coordinated, including after an interrupted process; no such capability or
startup recovery currently exists.

The JSON export uses format `nuvora-data-export`, version 2. It includes
tasks, categories, notes, reminders, all persisted settings and onboarding
progress, and historical Insights snapshots; archived and logically deleted
records are included. Metadata identifies the backup, installed app version,
creation time, SQLite schema versions and record counts (settings counts as
one logical record). Categories currently store only an ID and a name.
Analytics period dates and first-week dates are civil dates, while event
timestamps are UTC. Modules are read sequentially, not as a single
cross-database snapshot: concurrent changes may yield an inconsistent
export, which validation rejects when an invalid reference is detected.

The central validator checks the format, required fields and datasets, size
(20 MiB), counts (100,000 records per dataset), supported schema versions,
types, timestamps, enum values, IDs and cross-dataset references. Reserved
onboarding IDs may legitimately reference entities not yet created. A reminder
link may identify either a task or a note: the current UI permits its type to
differ from the linked entity, and the scheduler resolves both. The
format has no checksum or authenticity signature; structural validation does
not detect all valid-looking modifications. Notification ID mapping tables
are device-specific and are deliberately not exported.

Version 1 has five datasets and omits Analytics and detailed onboarding
progress. Validation identifies these omissions without inventing values.
A future restore must explicitly warn that v1 replaces Analytics with an
empty history and request a decision about the missing onboarding progress.

`BackupRestoreStagingService` builds the six current schemas in a private,
uniquely named directory without opening or modifying the active databases.
It uses the existing FFI SQLite factory for isolated staging, not the native
sqflite connections used by the app. Each database is checked against the
current datasource schema, `integrity_check`, and the backup records. The
original validated JSON is retained in the private staging metadata for later
revalidation and is removed with the staging. The FFI adapter documents
Android and iOS support; Android staging has been exercised on an emulator,
while iOS has not been validated.

Staging rejects sub-millisecond timestamps. Like export validation and reminder
navigation, it accepts a linked task or note regardless of the reminder type,
while rejecting missing targets and preserving both fields unchanged. V1
uses the current schema's mandatory onboarding defaults only as placeholders;
metadata marks them unknown and requires a subsequent explicit decision.
`withStaging` provides a temporary, read-only session rather than paths or
database handles. It permits one dataset read at a time, waits for started
reads before releasing its lease, and rejects use after the callback ends.
A callback or read failure retains the lease; uncertain connection or file
ownership retains the files. Stale leases and uncertain remnants are not
automatically removed; a future recovery protocol must resolve them. As with
other in-process APIs, code that independently accesses private filesystem
paths bypasses these protections. This is not a restore or a cross-database
journal.

Nuvora cannot restore this JSON. In particular, sequential writes to the
separate Tasks, Categories, Notes, Reminders, and Settings databases could
leave a partially restored installation after a failure or interruption.
The SQLite datasource caches open connections and currently provides no
cross-module restore coordinator or startup recovery. A safe implementation
must validate all records and relationships first, coordinate existing
connections and writers, and prove crash recovery across all affected
databases before exposing replacement. Notification reconciliation also
requires explicit handling. Staging and individually replacing database files
alone is insufficient: interruption between replacements requires a durable
recovery protocol before any datasource opens. A multi-database SQLite
transaction would need its journal mode, platform behavior, and concurrent
writers verified. The current export is not a reliable rollback snapshot, so
neither rollback nor an automatic pre-restore backup is currently provided.

---

## Reminder notifications

SQLite reminders are the source of truth. Reminder changes trigger an
asynchronous, serialized reconciliation; startup and permission changes also
reconcile pending notifications. Stable notification IDs are stored in the
reminders database, and failures are logged without failing reminder CRUD.

Reminders linked to tasks inherit the task's daily, weekly, or monthly repeat
setting. One-off reminders retain their saved instant. Recurring occurrences
use the reminder's saved device time zone and the task recurrence calculator;
legacy reminders without a zone use the current device zone on first sync.
Nonexistent local times advance to the first valid instant, and ambiguous times
use the earlier instant. Unknown related items are not scheduled.

Occurrence IDs are persisted separately from one-off IDs. Notification APIs
are not transactional: failed operations are logged, newly scheduled
occurrences are rolled back when possible, and later reconciliations retry.
Android uses exact scheduling when available and otherwise uses inexact
scheduling, which may be delayed. Scheduling is limited to the earliest 64
pending notifications on iOS and 500 on Android, less notifications belonging
to other features. Future occurrences beyond the limit require a later sync;
already scheduled occurrences do not require the app to remain open. Other
platforms do not schedule reminders. The bundled timezone database has a 2037
transition cutoff for some zones; those recurring occurrences are not scheduled
from 2038 onward until a newer database is available.

---

## Core Infrastructure

### Database Layer (`lib/core/database/`)

All SQLite datasources inherit from `SqliteDatasourceBase` to eliminate boilerplate and ensure consistency.

#### SqliteDatasourceBase

**Purpose:** Handles platform-aware database factory resolution, connection lifecycle, and migration hooks.

**What it provides:**
- `db` getter: Lazy-initialized, singleton database connection with concurrency guards
- Platform detection: Android/iOS (native sqflite) vs Desktop (FFI)
- Schema migration hooks: `onCreateSchema()`, `onUpgradeSchema()`
- Automatic logging

**What it does NOT provide:**
- Entity serialization (`toMap()`, `fromMap()`)
- CRUD operations
- Domain-specific logic

**Usage in new feature:**

```dart
class SQLiteRemindersDataSource extends SqliteDatasourceBase 
    implements ReminderDataSource {
  
  SQLiteRemindersDataSource({
    super.databaseFactory,
    super.databasePath,
  });

  @override
  String get databaseName => 'nuvora_reminders.db';
  
  @override
  int get databaseVersion => 1;
  
  @override
  String get tableName => 'reminders';

  @override
  Future<void> onCreateSchema(Database db, int version) async {
    // Schema definition here
    await db.execute('''
      CREATE TABLE $tableName (
        id TEXT PRIMARY KEY,
        ...
      )
    ''');
  }

  @override
  Future<void> onUpgradeSchema(Database db, int oldVersion, int newVersion) async {
    // Migration logic here
  }

  // CRUD operations below
  @override
  Future<List<Reminder>> getReminders() async {
    final database = await db;
    final rows = await database.query(tableName);
    return rows.map(_reminderFromMap).toList();
  }
  
  // ... other CRUD methods
}
```

---

## Feature Structure

Each feature must follow this exact structure:

### 1. Domain Layer (`lib/features/<feature>/domain/`)

```
domain/
├── entities/
│   ├── <entity>.dart          # Immutable entity with copyWith
│   └── <entity_stats>.dart    # Optional: aggregation models
├── repositories/
│   └── <entity>_repository.dart  # Abstract interface (no implementation)
```

**Entity Requirements:**
- Immutable (@immutable annotation)
- copyWith() method for updates
- All fields with meaningful defaults
- Supports soft-delete (deletedAt field)
- Has updatedAt timestamp

**Repository Requirements:**
- Pure abstract interface
- No implementation logic
- Operations must support domain invariants

Example:

```dart
import 'package:flutter/foundation.dart';

@immutable
class Reminder {
  const Reminder({
    required this.id,
    required this.taskId,
    required this.scheduledTime,
    required this.type,
    this.enabled = true,
    required this.createdAt,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? createdAt;

  final String id;
  final String taskId;
  final DateTime scheduledTime;
  final ReminderType type;
  final bool enabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  Reminder copyWith({...}) => Reminder(...);
}

abstract class ReminderRepository {
  Future<List<Reminder>> getReminders();
  Future<void> createReminder(Reminder reminder);
  Future<void> updateReminder(Reminder reminder);
  Future<void> deleteReminder(String reminderId);
}
```

### 2. Data Layer (`lib/features/<feature>/data/`)

```
data/
├── datasources/
│   ├── <entity>_datasource.dart         # Abstract interface
│   └── sqlite_<entity>_datasource.dart  # Concrete implementation
└── repositories/
    └── <entity>_repository_impl.dart    # Repository implementation
```

**DataSource Requirements:**
- Mirror repository interface exactly
- Handle CRUD operations
- Implement domain exceptions
- All operations are transactional

**Repository Implementation:**
- Normalizes data (UUID migration, timestamp stamping)
- Validates domain invariants
- Logs operations
- Delegates to datasource

Example:

```dart
class ReminderRepositoryImpl implements ReminderRepository {
  const ReminderRepositoryImpl({required this.dataSource});
  
  final ReminderDataSource dataSource;
  static const Uuid _uuid = Uuid();
  static final AppLogger _log = AppLogger('ReminderRepository');

  @override
  Future<void> createReminder(Reminder reminder) async {
    final normalized = reminder.copyWith(
      id: _shouldReplaceId(reminder.id) ? _uuid.v4() : reminder.id,
      updatedAt: DateTime.now(),
    );
    _validate(normalized);
    await dataSource.createReminder(normalized);
    _log.debug('Reminder created', normalized.id);
  }

  void _validate(Reminder reminder) {
    if (reminder.taskId.trim().isEmpty) {
      throw const ReminderValidationException('taskId cannot be empty');
    }
  }
}
```

### 3. Application Layer (`lib/features/<feature>/application/`)

```
application/
└── controllers/
    ├── <entity>_controller.dart       # Pure business logic orchestrator
    └── <entity>_provider.dart         # Riverpod DI setup
```

**Controller Requirements:**
- Thin orchestration layer
- Delegates to repository
- No Riverpod dependencies
- All methods are async and delegated

**Provider Requirements:**
- Dependency injection chain: DataSource → Repository → Controller → FutureProvider
- Export only necessary providers
- StateProviders for local UI state (filters, search queries)

Example:

```dart
class ReminderController {
  const ReminderController({required this.repository});
  
  final ReminderRepository repository;

  Future<List<Reminder>> loadReminders() => repository.getReminders();
  
  Future<void> createReminder(Reminder reminder) => 
    repository.createReminder(reminder);
  
  Future<void> deleteReminder(String id) => 
    repository.deleteReminder(id);
}

// Providers
final reminderDataSourceProvider = Provider<ReminderDataSource>(
  (ref) => SQLiteReminderDataSource(),
);

final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => ReminderRepositoryImpl(
    dataSource: ref.read(reminderDataSourceProvider),
  ),
);

final reminderControllerProvider = Provider<ReminderController>(
  (ref) => ReminderController(
    repository: ref.read(reminderRepositoryProvider),
  ),
);

final remindersProvider = FutureProvider<List<Reminder>>(
  (ref) => ref.read(reminderControllerProvider).loadReminders(),
);
```

### 4. Presentation Layer (`lib/features/<feature>/presentation/`)

```
presentation/
├── screens/
│   ├── <entity>_list_screen.dart
│   └── create_<entity>_screen.dart
└── widgets/
    └── <entity>_item.dart
```

**Screen Requirements:**
- Use ConsumerWidget/ConsumerStatefulWidget for Riverpod
- Watch providers for state
- Handle loading/error/data states explicitly
- Show SnackBars for errors
- Use loading guards to prevent double-submit
- Use ValueKey(entity.id) for list items

**Widget Requirements:**
- Pure, composable UI components
- Accept callbacks for user actions
- No direct repository access

Example:

```dart
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(remindersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: remindersAsync.when(
        data: (reminders) => ListView.builder(
          itemCount: reminders.length,
          itemBuilder: (context, index) {
            final reminder = reminders[index];
            return ReminderItem(
              key: ValueKey(reminder.id),
              reminder: reminder,
              onDelete: () async {
                try {
                  await ref.read(reminderControllerProvider)
                    .deleteReminder(reminder.id);
                  ref.invalidate(remindersProvider);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Failed to delete')),
                    );
                  }
                }
              },
            );
          },
        ),
        loading: () => const CircularProgressIndicator(),
        error: (err, st) => Center(child: Text('Error: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToCreate(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }
}
```

---

## Testing Patterns

Each layer must be tested independently:

### Unit Tests (`domain/` and `application/`)
- Test business logic in isolation
- Use fake implementations of dependencies
- Test error paths

### Integration Tests (`data/`)
- Test datasource with real SQLite (in-memory)
- Test repository with fake datasource
- Test migrations and schema

### Widget Tests (`presentation/`)
- Test UI rendering
- Test user interactions
- Mock providers with ProviderContainer

### Benchmark Tests (`data/`)
- Test performance with 10k+ records
- Verify indexes work correctly
- Measure query times

Example:

```dart
void main() {
  late FakeReminderRepository repo;
  late ReminderController controller;

  setUp(() {
    repo = FakeReminderRepository();
    controller = ReminderController(repository: repo);
  });

  test('loadReminders delegates to repository', () async {
    repo.reminders = [_reminder(id: '1')];
    final result = await controller.loadReminders();
    expect(result, hasLength(1));
  });

  test('propagates repository errors', () async {
    repo.throwOnCreate = Exception('fail');
    await expectLater(
      controller.createReminder(_reminder()),
      throwsException,
    );
  });
}
```

---

## Error Handling

### Exception Hierarchy

Each feature defines its own exception hierarchy:

```dart
class ReminderException implements Exception {
  const ReminderException(this.message);
  final String message;
}

class ReminderNotFoundException extends ReminderException {
  const ReminderNotFoundException(String id) : super('Reminder not found: $id');
}

class ReminderValidationException extends ReminderException {
  const ReminderValidationException(super.message);
}
```

### Datasource Error Handling

Datasources must convert low-level errors to domain exceptions:

```dart
try {
  await database.insert(tableName, map);
} on DatabaseException catch (e) {
  if (e.isUniqueConstraintError()) {
    throw ReminderAlreadyExistsException(reminder.id);
  }
  rethrow;
}
```

---

## Logging

Use the structured logger provided by `AppLogger`:

```dart
final AppLogger _log = AppLogger('ReminderRepository');

_log.debug('Creating reminder', reminderId);    // Low-level operation
_log.info('Reminder created', reminderId);      // High-level event
_log.warning('Stale reminder', reminderId);     // Potential issue
_log.error('Failed to sync', error);            // Error event
```

---

## Code Organization Rules

✅ **DO:**
- Keep layers strictly separated
- Use dependency injection for all dependencies
- Write immutable entities
- Test at multiple layers
- Use feature-specific exceptions
- Implement soft-delete for all entities
- Add indexes to datasources for performance

❌ **DON'T:**
- Access repositories from presentation layer (use controllers)
- Put business logic in UI
- Share repository implementations between features
- Create generic base classes unless used by 3+ features
- Mix domain logic with persistence logic
- Put timestamps in IDs

---

## Adding a New Feature: Step-by-Step

1. **Define domain** (`lib/features/<feature>/domain/`)
   - Create entity with immutable, copyWith, timestamps
   - Define repository interface

2. **Implement data layer** (`lib/features/<feature>/data/`)
   - Create datasource interface (same as repository)
   - Implement SQLiteDataSource extending SqliteDatasourceBase
   - Implement repository adding validation/normalization

3. **Create application layer** (`lib/features/<feature>/application/`)
   - Create controller (thin delegation)
   - Set up Riverpod providers (DI chain)

4. **Build presentation** (`lib/features/<feature>/presentation/`)
   - Create screens and widgets
   - Use ConsumerWidget, ref.watch, error handling

5. **Test all layers**
   - Unit tests for entities and controllers
   - Integration tests for datasource
   - Widget tests for screens
   - Benchmark tests for performance

6. **Document if patterns diverge**
   - If your feature needs different patterns, update this guide

---

## FAQ

**Q: Should I inherit from BaseSomething?**  
A: Only from `SqliteDatasourceBase`. Base repositories or controllers are premature abstraction.

**Q: Can features share code?**  
A: No. Each feature is independent. Use `lib/core/` for truly shared infrastructure only.

**Q: How do I handle complex queries?**  
A: Keep them in the datasource. If they're complex, add a helper method.

**Q: Can I put validation in the UI?**  
A: UX validation yes (form validation). Domain validation always in repository/datasource.

**Q: How many providers do I need?**  
A: Minimum: DataSource, Repository, Controller, FutureProvider. Add more for filters, search queries.

