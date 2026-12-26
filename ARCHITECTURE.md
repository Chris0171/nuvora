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
The JSON v2 export includes these values, and Settings restores them along with
the other backed-up datasets.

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
read/modify/write operations and publishes the saved state after that
operation's lease ends, so its listeners do not inherit that lease.

Protected callbacks use structured concurrency: they must await every
asynchronous task that can use their SQLite lease, including SQL futures and
any concurrent descendants. They must not launch SQLite work with `unawaited`
that can outlive the callback. When concurrent nested work is needed, enter it
through the existing gate or SQL scope and await its completion; the gate and
scopes also drain operations that were already registered. There is no
registration API for arbitrary Futures.

An exception does not bypass the drain. A maintenance timeout does not cancel
active work or release the gate; it remains blocked until the original drain
finishes and explicit recovery permits progress. Maintenance exit is
asynchronous and cannot reuse or release an expired lease. A Future that never
completes can therefore keep the gate blocked indefinitely.

The datasource connection is private. `withDatabase` supplies a scoped SQL
capability rather than a sqflite connection or transaction; outstanding SQL
and transactions drain before the scope ends, and later calls on escaped
capabilities fail. SQL scopes, transactions and batches also reject calls
from an unrelated async zone while the scope is still open. Creation and
migration callbacks receive a scoped schema capability instead of the raw
connection; their started SQL is drained before the callback completes.
Normal and maintenance scopes do not expose raw transaction-control SQL.
Datasources cannot select another gate or inject an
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
operations. Closing the shared connection drains this isolate only; it is not
safe authorization to replace or restore the active file. A future restore
must coordinate other engines, notification side effects, and recovery.

SQLite access inventory:

- **A:** `NuvoraDatabase` opens and caches the active connection per isolate.
  `SqliteDatasourceBase.withDatabase` scopes its operations. Task, Category,
  Note, Reminder, Settings and Analytics use this entry point; schema creation
  and migration execute during the gated open.
- **B:** No raw active connection is returned by a datasource. Escaped SQL
  and schema capabilities expire; unregistered asynchronous work itself is
  not tracked and must still follow the structured-concurrency contract.
- **C:** `DatabaseFactoryResolver` resolves the factory privately inside the
  datasource library and exposes only the staging path. Code that imports
  sqflite or FFI and opens SQLite independently can still bypass the gate;
  neither Dart library privacy nor a source-level check is a runtime security
  boundary. Datasource path/factory overrides and `NuvoraDatabase.forTesting`
  now reject mobile, profile/release and non-test processes; this is a
  configuration guard, not a security boundary against arbitrary code.
- **D:** No production FFI open of an active database was found. The test
  fixture and the independent-connection gate test intentionally use FFI
  on temporary test databases and demonstrate this bypass.
- **E:** `BackupRestoreStagingService` opens isolated staging files and
  in-memory schema references through FFI, and closes those connections.
  Its test-only hooks and root override have no current production callers
  and are rejected in release and on mobile.
- **F:** Code outside these audited callers, native plugin internals, other
  isolates or processes, and hostile filesystem changes are not controlled
  by this isolate-local gate or verified by the source-level check.

GAP-005B4F native-boundary investigation (not implemented):

- The installed sqflite Android and Darwin plugins are both version 2.4.3.
  Android registers a channel handler per engine but keeps its database map,
  IDs and worker pool in static process-local state. Detaching an engine
  removes its handler; that method does not drain the worker pool or close
  its databases. Darwin registers a plugin instance per registrar, with
  instance-local database maps and queues. Neither implementation consults
  the Nuvora gate.
- Open is not the only boundary. Both plugins dispatch query, insert, update,
  execute, batch, cursor continuation and close against existing IDs; delete
  and Android locale changes also affect database state. Android enqueues work
  on its worker pool. Darwin opens its database queue synchronously and
  dispatches preparation and subsequent database work asynchronously. A SQL
  request can be deferred behind a transaction on either platform. Android
  may report query success before its cursor cleanup, and a paged cursor can
  remain open. A callback or a returned dispatch method alone is therefore
  not proof that all native work and resources have drained. Android logs
  exceptions from database close without propagating them to the close result;
  Darwin's database close returns success even after a SQLite close error.
  A future protocol cannot infer verified closure from those results alone.
- A possible future design would place admission inside every registered
  plugin instance, before opening, reusing or manipulating a protected
  connection. It must track actual queued and running native work,
  transactions and cursors to their real completion, including errors and
  engine destruction. Existing transactions must retain enough authority to
  finish or safely abort while new root operations are blocked. A plugin
  wrapper or fork would need to cover all entry points and every engine;
  sqflite currently exposes no Nuvora authorization hook. This is a design
  candidate, not an implemented or validated guarantee.
- Process-local admission alone cannot coordinate separate processes. A
  cross-process admission turnstile and locks, with process-local accounting,
  are candidates for preventing new work and draining prior work without
  blocking the plugin worker needed to complete it. A maintenance owner
  dying releases OS locks; fail-closed recovery additionally requires durable,
  verifiable evidence of incomplete maintenance and an independently
  authorized recovery protocol. Neither durability nor safe recovery is
  established by a lock or timeout alone.
- Staging uses separate FFI files and must not receive authority over active
  databases merely because filenames match. Any future exclusion must identify
  protected files reliably, fail closed for uncertain identities and account
  for aliases, links, races and SQLite operations such as `ATTACH`. Current
  staging creates unique directories and checks file types, but does not
  prove isolation against hostile filesystem changes or arbitrary FFI code.
- An isolated Android emulator experiment used one temporary SQLite database,
  separate native processes, an advisory file lock and an incomplete-owner
  marker. It observed a query finish before a waiting exclusive lock, rejected
  cooperative access through an already-open connection during exclusivity,
  and rejected subsequent admission after an owner process exited abruptly.
  It did not use sqflite or Flutter engines, prove marker durability, or
  implement recovery. The earlier two-engine experiment did not validate
  sqflite native-boundary integration. Darwin has only been inspected
  statically on Windows.

GAP-005B4G isolated Android plugin experiment (not integrated):

- A temporary copy of `sqflite_android` 2.4.3 intercepted database calls in
  `SqflitePlugin.onMethodCall`, counted accepted requests and worker tasks in
  `DatabaseWorkerPool.post`, and tracked the tested transaction IDs until
  commit. A test hook in `Database.doQuery` held a query after its SQLite work
  and before cursor cleanup. The process-local experimental coordinator was
  shared by plugin instances; its separate control channel requested
  maintenance but did not authorize SQLite calls itself.
- On an isolated Android API 37 emulator, three runs passed with independent
  Flutter engines and a temporary database. Maintenance waited for the held
  native task and for a transaction continuation, rejected a second maintenance
  owner, and rejected opening, querying an existing connection, writes,
  batches and close during exclusivity. An engine created during maintenance
  was also rejected; both earlier engines resumed after release. Destroying
  an engine with a held native query did not prematurely grant maintenance.
- The existing staging service was exercised from a copied application
  library during that exclusivity. It prepared, read and deleted separate FFI
  staging files, rejected the active test path as an ID and left the active
  test database bytes unchanged. This does not establish protection from
  filesystem aliases, races or independent FFI access to an active path.
- These results cover the tested paths, not a production protocol. The
  experiment blocked paged cursors rather than supporting their lifetime,
  tracked only the tested transaction protocol, and did not verify all
  error, close, detached-engine or SQL variants. Admission covered all plugin
  databases rather than safely identifying the six active files. The
  coordinator was process-local; it did not cover multiple processes,
  persistent owner failure or recovery. It did not integrate the production
  Dart gate or the six production datasource connections. The experimental
  source, APK, test data and emulator were removed; no iOS test was run.

GAP-005B4H Android multiprocess experiment (not integrated):

- **PARTIALLY DEMONSTRATED:** A new disposable copy of `sqflite_android`
  2.4.3 was reconstructed because the B4G copy had been deleted. Admission
  was placed in `SqflitePlugin.onMethodCall`, not in the auxiliary control
  channel. `DatabaseWorkerPool.post` retained accepted queued and running
  tasks through their `finally` blocks; requests and dispatches were counted
  separately, and the tested transaction ID remained pinned until commit.
  Existing connections were checked on every intercepted call. The copy
  intercepted open, close, query, insert, update, execute, batch, delete,
  cursor continuation and Android locale calls; paged cursors were rejected,
  not supported. The control channel only requested or released maintenance.
- **PARTIALLY DEMONSTRATED:** A process-static coordinator aggregated
  references from its Flutter engines. Two stable `FileChannel` lock files in
  the experimental app's private cache implemented a shared/exclusive
  turnstile and a shared/exclusive work lock. A normal root request took the
  shared turnstile briefly, checked the state file and retained a process-wide
  shared work lock until its references drained. Maintenance acquired the
  exclusive turnstile, then waited on another thread for an exclusive work
  lock. The linearization point that closes cross-process admission is
  acquisition of the turnstile, not merely calling the request API. Already
  pinned transaction continuations could finish while admission was closed.
  The locks were cooperative, not access controls for arbitrary SQLite code.
- **PARTIALLY DEMONSTRATED:** Each process had a random instance UUID and each
  plugin owner had a separate UUID; PID was recorded only for observation.
  Live ownership depended on held OS locks and the owning plugin instance,
  not PID, age or a timeout. No generation or fencing token was implemented:
  the experiment did not prove safety if a live process unexpectedly loses a
  lock while its native work continues. Timeouts only cancelled acquisition
  or draining; they did not declare another owner dead or release its locks.
  A drain timeout reopened admission while the previously admitted work
  continued, unlike the current Dart coordinator's fail-closed timed-out
  entry. No fairness or bounded acquisition guarantee was established.
- **PARTIALLY DEMONSTRATED:** An experimental `CLEAR`/`ACTIVE` state file
  was synced before granting maintenance and cleared on normal release.
  It contained no journal of database changes and did not implement recovery.
  Killing the maintenance owner caused later cooperative operations to be
  rejected as dirty even after its OS locks disappeared. There was no safe
  way in the experiment to clear that condition after unknown changes.
  Initialization, torn writes, filesystem failure, directory durability,
  power loss, reboot and recovery of partially changed databases were not
  validated; this marker is not a production recovery protocol.

On an isolated Android API 37 x86_64 emulator, an activity and two bound
services ran in three distinct Android processes with separate Flutter engines.
Another engine in the activity shared its process coordinator. Only two
temporary database files and a separate temporary FFI staging fixture were
used; the six application databases were not opened. A scalar test function
registered through Android `SQLiteDatabase.setCustomScalarFunction` held
queries inside a real SQLite call, rather than after cursor cleanup. The
following observations are limited to that emulator and experimental build:

| Scenario | Classification and observed result |
| --- | --- |
| Concurrent normal operations | **DEMONSTRATED:** both processes were simultaneously inside held SQLite queries in three rounds; one round used the same database file and two used different files. |
| Drain and old connections | **DEMONSTRATED:** while both calls were held, a third process remained in `DRAINING`; new queries on old connections were rejected. Releasing only one call did not grant exclusivity; after both completed it was granted. |
| Admission during exclusivity | **DEMONSTRATED** for the exercised open, query, execute, insert, update, SQL delete, batch, close and delete-database calls; a second engine in the original process was also rejected. Unsupported and untested entry points are not covered. |
| Competing maintenance | **DEMONSTRATED:** five starts synchronized against Android's monotonic clock, with observed attempt times within 0–1 ms, produced exactly one exclusive owner and one acquisition timeout each. |
| Timeouts and exception | **DEMONSTRATED:** separate 250 ms acquisition and drain timeouts granted no exclusivity; admission resumed after the cancelled drain. A real SQLite missing-table error left no counted authorization and subsequent maintenance succeeded. |
| Transaction | **PARTIALLY DEMONSTRATED:** one previously admitted transaction continued querying and committed while a different process was draining; maintenance then entered. Other transaction and error variants were not exhaustively tested. |
| Normal termination | **DEMONSTRATED** for a worker that closed its test connection and voluntarily exited: a subsequent exclusive acquisition succeeded. |
| Forced death during SQLite | **PARTIALLY DEMONSTRATED:** in three rounds a worker was killed while the scalar function was entered inside SQLite. Its pending request ended as `REMOTE_DIED`, the old PID was absent, and the waiting process then acquired exclusivity. A newly created process with a different UUID was rejected during maintenance and reopened the temporary database after release. This does not prove completion of all possible kernel I/O or database consistency after arbitrary writes. |
| Engine disappears, process lives | **DEMONSTRATED** for the held query: destroying its Flutter engine left two native references and maintenance pending while the process remained alive; only resuming and completing the native work allowed exclusivity. |
| Interrupted release | **PARTIALLY DEMONSTRATED:** an injected interruption after releasing the exclusive work lock but before releasing the turnstile kept new SQL and another maintenance request out; retry by the same owner released it. Other interruption points and actual process death at that exact point were not tested. |
| Maintenance owner dies | **PARTIALLY DEMONSTRATED:** after forced owner death the state marker remained `ACTIVE`, a normal query was rejected and a new maintenance attempt returned `DIRTY`. Safe recovery and resumption after unknown maintenance changes remain **NOT VERIFIED**. |
| Independent FFI | **DEMONSTRATED BYPASS:** `sqflite_common_ffi` 2.4.2 in another process read the temporary file representing an active database during exclusivity. A different FFI staging file also worked. The staging service itself was not rerun in B4H, and this result does not authorize staging to access an active file. |

The global plugin gate in this experiment did not identify the six active
files or distinguish a plugin-opened staging path. Filesystem aliases, links,
`ATTACH`, uncooperative FFI/native opens, paged cursors and all close/error
paths remain unresolved. The B4H experiment adds real process coordination
and a query held inside SQLite to B4G, but it does not integrate with the
production `SqliteOperationGate`, `SqliteMaintenanceCoordinator`, private
factory, staging leases or any production datasource. In particular, the
current Dart gate is isolate-local and waits normal callers; the experimental
native gate rejected new callers and its cancelled drain reopened admission.
The tested lock behavior is not a proof of safe ownership transfer after all
possible native or filesystem work.

For iOS, **NOT VERIFIED**, the corresponding reception point is
`SqflitePlugin.m`'s `handleMethodCall:result:`; each registrar has its own
plugin instance and database map. A proposed implementation would share
process-local accounting among those instances, instrument existing IDs and
the asynchronous database queues in `SqfliteDatabase.m` through actual
completion, and use cross-process shared/exclusive native file locks, such as
`fcntl` locks, on stable files in an appropriately entitled shared container.
Existing transactions and cursors, descriptor-close semantics, app-group
access, suspension, termination and fail-closed release/recovery would need
independent macOS/Xcode and device tests. No iOS implementation or validation
was performed.

Cleanup and reproducibility: the experimental plugin copy, Flutter app,
APK, test databases and isolated emulator were removed; its app was uninstalled
and no test processes remained. The scaffold rewrote its disposable lockfile
despite `--no-pub`; it was recopied from the repository before building.
No repository dependency manifest changed.
However, `flutter build --no-pub` unexpectedly caused Gradle/CMake to write
into the shared Pub cache: `hosted/pub.dev` changed from 21,149 files and
SHA-256 aggregate `F0B27F69B42DCA5E5A73E9EA89A60453565B4F94C5F71292FA3B19BD56F076E4`
to 21,294 files and
`AD5584D153B75872B8B12D6611EBBCA14E4BCB98A54BD19B7E68708E310AE30C`.
The 145 additional files were under `jni-1.2.1/android/.cxx/Debug/413p4mh5`
and its CMake cache referred to the temporary probe; four
`.cxx/tools/profile/*/compile_commands.json` files were also recreated.
Excluding the 145 added files restored the old count but not the old aggregate.
The shared cache was not further altered or cleaned because its earlier
metadata contents were not captured and other users may use it. Thus the
requirement that the global Pub cache remain unchanged was **NOT MET**.

**GAP-005 remains pending.** Cross-process exclusion was observed for the
cooperative paths above, but arbitrary active-file access, safe recovery,
durability and iOS are not established. No journal, rollback or restore was
implemented or enabled.

GAP-005B4I Android FFI and owner-lifecycle audit (not integrated):

- **DEMONSTRATED audit:** `DatabaseFactoryResolver` selects native sqflite on
  Android/iOS and `sqflite_common_ffi` on desktop. `SqliteDatasourceBase`
  also accepts an injected FFI factory and path; a testing annotation is not
  a runtime access boundary. Staging opens its temporary files with
  `databaseFactoryFfi` and separately opens in-memory schema references.
  Tests and benchmarks also use FFI. These are distinct from intended mobile
  active-file access, but an FFI API can open an active file if given its
  path. A staging session or its lease is not authorization for an active
  file. `sqflite_common_ffi` 2.4.2 normally dispatches to a worker isolate
  and ultimately `sqlite3` 3.3.3; its public APIs also permit direct opens,
  statements and native handles without a cooperative wrapper.
- **PARTIALLY DEMONSTRATED:** In a disposable reconstruction of B4H, a
  native token retained the same work lock around the tested FFI operation,
  including asynchronous worker completion. A plugin query and a direct FFI
  SQLite query were simultaneously held inside SQLite in separate processes;
  maintenance remained draining. New cooperative plugin and FFI operations
  were rejected. A caller timeout and completion of the plugin query did not
  release the still-running FFI permit. Only completion of the FFI call
  allowed maintenance to enter. A missing-table exception released its
  permit. A second engine and an old plugin connection were rejected during
  exclusivity. This was not a complete implementation for arbitrary
  statements, transactions, cursors, callbacks, finalizers or async work.
- **DEMONSTRATED bypass:** An unwrapped direct `sqlite3` open read the
  temporary active-file fixture while the cooperative coordinator held
  exclusivity. A separate staging fixture was usable and the experimental
  helper rejected the exact active path, but this is not protection against
  aliases, links, `ATTACH`, path races, other FFI calls or native code. A
  wrapper cannot by itself enforce participation. Preventing bypass requires
  controlling every relevant native SQLite open and subsequent operation,
  including raw bindings and extensions, or an independently enforced OS
  access boundary; detecting unexpected opens also requires instrumentation
  whose coverage has not been demonstrated.
- **PARTIALLY DEMONSTRATED:** Killing a process while its FFI isolate was
  inside a real SQLite scalar callback released its OS locks; the waiting
  maintenance process acquired exclusivity and a new process was rejected.
  This observation does not establish completion of all possible filesystem
  work or consistency after an interrupted write. Killing only the Dart
  isolate left one native FFI permit and the owner draining even after the
  isolate exit was observed; availability recovery was not demonstrated.
  A lost Flutter connection is not proof that native work stopped.
- **PARTIALLY DEMONSTRATED:** Killing an owner before publishing `ACTIVE`,
  while the test explicitly withheld all maintenance SQLite capability,
  left `CLEAR` and a later read succeeded. Killing an owner after publication
  left `ACTIVE`, rejected cooperative plugin and FFI calls and caused a
  subsequent acquisition to report dirty. Killing it during the injected
  release point likewise left `ACTIVE` and rejected a query. Removing the
  state file in a separate test made cooperative plugin and FFI opens fail
  with an error; this does not cover descriptor loss, replacement of lock
  inodes, torn writes, disk failure, restart or power loss.

Proposed contract, **NOT VERIFIED as a complete implementation**:

1. All cooperative access to active databases, whether from sqflite, FFI,
   an engine, isolate or process, must enter the same native admission
   protocol before opening or executing. Locks and per-process accounting
   must cover queued and running native work through actual completion,
   including close, failures, transactions, cursor continuation and any
   work retained beyond a Dart callback. Cancellation, timeout or engine
   disappearance must not release a still-running operation. Existing
   connections must be checked on every relevant operation.
2. Maintenance closes admission globally, drains all authorized work, and
   holds exclusive OS ownership. Its identity is bound to the live lock
   owner and a unique instance, not to PID, marker age or a timeout. No
   maintenance SQLite capability may be issued until an interrupted-state
   marker is durably published. A unique identity or generation is not a
   fencing guarantee: if locks can be lost while work continues, every
   operation needs enforceable fencing at the SQLite boundary or the process
   must stop. That failure mode and any fencing mechanism remain unverified.
3. Distinguish the live OS lock, owner identity, persistent marker and active
   work. Normal release may reopen admission only after all maintenance work
   finishes and the state is safely cleared. Process death releases its OS
   locks, but an interrupted or uncertain marker must fail closed. A free
   lock can recover coordinator ownership, not certify the six databases.
   Independent validation and an appropriate future recovery procedure are
   required before clearing uncertainty; neither is implemented here.
4. Staging files and in-memory references remain separate from active-file
   authorization and retain their existing sessions and leases. File identity
   must withstand aliases, replacement, `ATTACH` and races before granting any
   exemption; exact-string path checks are insufficient. Uncooperative
   access remains outside a merely advisory protocol.

The Android experiment used temporary fixtures only, not the six application
databases. iOS multiprocess locking and SQLite interception remain a design
proposal requiring separate macOS/Xcode and device validation. The FFI
coverage and interrupted-maintenance recovery gaps remain open; no journal,
rollback, restore, production integration or recovery was implemented.
The experimental app, local dependency copies, test files and isolated
emulator were removed, the app was uninstalled and its Gradle daemon stopped.
The dependency manifests retained their initial hashes. The shared Pub cache
still contained 21,294 files with aggregate SHA-256
`AD5584D153B75872B8B12D6611EBBCA14E4BCB98A54BD19B7E68708E310AE30C`,
matching the B4I starting point after the separately documented B4H incident.

GAP-005B4J FFI/staging isolation audit (historical; see current configuration
guards under Unified active database):

- **DEMOSTRADA:** On Android and iOS, the normal datasource providers use
  sqflite; on desktop, `DatabaseFactoryResolver` selects
  `databaseFactoryFfi` for the active databases. This desktop FFI access
  goes through the current Dart datasource gate, not a native multiprocess
  coordinator. The public datasource constructors also accept an injected
  FFI factory and path; `@visibleForTesting` is not a runtime restriction.
  The inspected production providers do not currently pass those arguments,
  but another caller can use them to open an active file with FFI. Therefore
  active-file FFI access cannot be declared impossible or globally coordinated.
- **PARCIALMENTE DEMOSTRADA:** Staging uses FFI for generated session files
  under its staging root and for in-memory schema references. The imported
  backup supplies records and metadata, not SQLite paths. File names come from
  the six fixed datasource names; public session IDs must match the staging
  ID pattern. No path or database connection is returned by a session. The
  existing lease permits one read at a time, drains started reads, and rejects
  expired or unauthorized session access.
- **PARCIALMENTE DEMOSTRADA:** Before each file-backed FFI open, the service
  checks the staging root and session directory without following a final
  symlink, rejects non-files and symlinks at the database and SQLite sidecar
  paths, and compares their filesystem identity against the six default
  active database paths and existing sidecars. This detects hard links to
  those known files, not merely equal path strings. Missing active sidecars
  are not identities that can be compared. A failure prevents the attempted
  open; suspicious cleanup entries are retained instead of followed.
- **DEMOSTRADA on Windows for the tested fixtures:** The focused suite
  exercised normal staging; active and traversal IDs; manipulated backup and
  owner metadata; symlinked root, database and WAL paths; and hard links to a
  simulated active database during creation and inspection, including a WAL
  path. Existing tests cover expired sessions, concurrent lease contention,
  draining and cleanup. All six simulated active databases retained their
  checked bytes and records. Symlink and hard-link cases were not skipped on
  this host. These are not Android/iOS device tests.
- **NO VERIFICADA:** The checks are path-based preflight checks, not atomic
  open-by-handle confinement. Another actor able to modify staging directories
  can replace a checked path or ancestor before SQLite opens it or before
  cleanup; symlink resolution and identity comparison do not close this
  race. Hard links to files outside the known active paths are not generally
  detected, and injected non-default active paths are not inventoried. Native
  code or direct FFI can bypass staging entirely. Protection against
  noncooperative same-UID code, filesystem replacement, platform-specific
  link semantics and active sidecar races requires further work and device
  validation.

The staging FFI operations are independent of global coordination only
under a trusted-filesystem and exclusive-directory assumption that has not
been established as a complete enforcement boundary. They must not be
declared universally isolated from active files. GAP-005 remains open;
neither the native coordinator nor the separate isolate-owner recovery
problem was changed. No restore, rollback or journal was implemented.

GAP-005B4K staging configuration:

- The normal `BackupRestoreStagingService()` constructor takes neither a
  factory nor a path. Its FFI factory is now a private instance created by
  staging rather than the mutable `databaseFactoryFfi` global. A host test
  replaced that global with a failing factory and staging still completed.
- The existing public `forTesting` constructor remains for host fault
  injection, but now throws on Android, iOS and release builds before
  accepting its root or callbacks. Its private implementation is not
  accessible outside the library. Host tests exercise the test configuration;
  the platform rejection itself has not been run on Android or iOS.
- The service still derives its default root from
  `DatabaseFactoryResolver.stagingPath()`. That resolver obtains its base
  path from the sqflite factory, whose `setDatabasesPath` and global factory
  configuration can be changed by other code. Thus exclusive control of the
  root by staging is not established, even though an external constructor
  argument or backup metadata cannot choose an SQLite file. The resolver was
  not changed in this phase.
- The B4J identity checks remain preflight checks with a TOCTOU window.
  Symlink and hard-link replacement, noncooperative native access and
  filesystem races are not ruled out. Sessions, zones and leases retain their
  existing behavior; tests also reject reuse of an expired session after a
  later session is created.

GAP-005B4K is **PARTIAL**: direct mobile test-constructor configuration and
the mutable FFI factory selection are restricted, but the indirectly mutable
root and real Android/iOS behavior remain unverified. GAP-005 stays open.

Earlier pre-unification GAP-005 investigation status (historical):

- **PARTIAL:** On Android and iOS, staging now requests the native plugin's
  `getDatabasesPath` over the existing sqflite channel instead of deriving its
  root from the mutable Dart sqflite factory. The channel is used only for
  path discovery, not SQLite authorization. Null, empty and relative native
  paths fail closed. Host tests use a mocked channel and verify that changing
  the Dart factory's configured database path does not redirect staging.
  The original B4K root limitation above describes the earlier state.
- **NOT VERIFIED:** Native path discovery on an Android or iOS device. The
  file-identity checks still use the datasource resolver to identify the
  currently configured active paths; an already-open connection at a
  previously configured path may not be represented. Filesystem replacement
  between a check and an FFI open or cleanup remains possible. Staging is
  not a proven atomic confinement boundary.
- **NOT IMPLEMENTED:** Production native coordination across SQLite entry
  points, isolates, engines and processes; durable journal and recovery
  bootstrap; restore and rollback; and post-restore notification
  reconciliation. The earlier prototypes are not production implementations.
  At that stage, Settings stated that JSON exports could not be restored.
  A local Dart maintenance gate or a separate method channel cannot supply the
  missing global exclusion and recovery guarantees.
- Current v2 exports include persisted notification mappings. Earlier v1 and v2
  documents omit them; staging marks those mappings as unknown. Notification
  IDs are device-specific and require reconciliation before any future restore.

The current single-database implementation and its remaining limits are
described below. These earlier findings do not establish global exclusion.

### Unified restore: verified boundaries

Host tests using real SQLite FFI connections show that the isolate-local
maintenance gate blocks datasource reads but does not stop an independently
opened connection from reading and writing the same file. A separate WAL test
shows that a reader can still see the previous snapshot while another
connection holds `BEGIN EXCLUSIVE` and writes. These tests do not establish
Android or iOS multi-engine behavior. The registered background notification
callback currently only logs; these tests do not claim that it accesses SQLite.

An internal staging-application service now reads the verified staging session,
drains isolate-local operations and replaces all six datasets and notification
mappings in one transaction on the shared connection. The same transaction
persists a reconciliation marker with the previous device's notification
mappings; a second restore is rejected while that marker remains. It compares
all stored rows before commit. If application fails, it verifies the previous
rows before releasing maintenance; an uncertain result keeps maintenance
blocked. A staging lease is retained when its own read fails, as required by
the staging contract.

The internal orchestrator invalidates data providers and rebuilds the shell
after a confirmed commit, then serializes notification reconciliation with the
existing scheduler. Pending requests are canceled only when their IDs and
payloads match previous mappings. A failure retains the marker; startup attempts
reconciliation before launching the UI. Older v2 backups without mappings do not supply
historical IDs; scheduling allocates IDs from the restored state while
protecting occupied IDs. Version 1 is rejected because Analytics and onboarding
progress are unknown, not known empty or completed.

Settings accepts JSON v2 files, validates them and asks for confirmation before
using this orchestration. It reports a committed restore separately from
pending notification synchronization. OS notification operations cannot be
rolled back by SQLite; a pending reconciliation marker is retained and blocks
another restore. Structural validation and staging integrity checks do not
authenticate a backup or detect every possible alteration.

The transaction service explicitly selects sqflite's non-exclusive
transaction, which in the installed sqflite_common version starts with
`BEGIN IMMEDIATE`. Its initial snapshot, marker, replacement and verification
all run after SQLite acquires the writer lock and before commit. Host tests use
the actual service and independent FFI connections, including one in a
separate Dart isolate, to check a prior writer, contending writes, rollback,
subsequent writes and integrity after reopening. If the lock cannot be
acquired, application fails without modifying data.

This SQLite lock serializes writers only while the transaction is active;
it does not drain work in other isolates, invalidate their cached state, or
prevent a stale logical operation from writing after commit. Readers may also
observe an earlier snapshot. The isolate-local gate remains complementary.
Schema v3 persists a data generation in the unified file; a restore increments it atomically
with the restored rows and marker. Task, note, reminder and settings reads
capture the generation in the same SQLite transaction as their data, and
full-entity updates compare it inside their write transaction. These edits
reject an older generation rather than overwriting restored data.

ID-based task completion and deletion, note deletion, and reminder activation
and deletion also check the generation supplied by the originating entity.
Category reads capture a generation used when creating a task with that
category; a reminder linked to a task or note carries its source generation.
Daily Analytics capture reads the generation before refreshing its input
providers and checks it atomically when inserting the snapshot.

Onboarding callbacks carry the generation of their displayed settings through
reservations, progress changes and entity creation. A creation that depends
on a reservation checks that generation in the same transaction as the insert;
independent creations do not require it. The scheduler checks the originating
reminder's generation when saving a timezone or either notification mapping;
a stale write aborts synchronization without clearing a recovery marker.
Category modification and deletion APIs do not currently exist. Callers that
omit an ID operation's generation default to zero and may be rejected after a
restore. No application background isolate currently writes SQLite; the
notification background callback only logs. Module datasources use the shared
connection. Staging uses separate temporary databases; test and external
connections can bypass application generation checks and are not production
writers. Refreshing providers alone cannot invalidate all outstanding values.
The production transaction service is connected to Settings. Host tests are
not Android or iOS device tests.

Further host tests exercise real SQLite transactions without replacing the
unified file. In WAL mode an established reader retains its old snapshot
across a writer's commit, and a competing writer with a short busy timeout
fails until the first writer commits. A separate Dart process exits
inside an uncommitted transaction after changing a temporary database; on
reopening, the previous rows remain. This is not a test of a production restore,
power loss, or Android/iOS recovery. Maintenance transactions now roll back
when a SQL error is recorded, including an unawaited error, before reporting
failure and allowing explicit coordinator repair.

Another host process exits after directly committing rows and a reconciliation
marker; reopening preserves both. This does not terminate the full restore
service between its commit and notification reconciliation.

Additional host tests run the actual restore orchestrator in a separate Flutter
test process and exit before commit, after commit, during cancellation, after
one schedule, and after the last schedule. They reopen the SQLite file and
resume with new services. Notification requests are represented by a durable
test double, not the native plugin or the operating system.

An Android API 37 emulator test used the native notifications plugin and a
test marker. Normal startup canceled the known old request, scheduled the
restored reminder, retained a foreign request, and cleared the marker. In a
second run the app was force-stopped immediately after the old cancellation
was logged. After reopening, the SQLite marker was absent but the plugin's
persisted scheduled-notifications cache still contained that old request.
The plugin writes this cache with asynchronous SharedPreferences `apply()` and
its pending-requests API reads that cache rather than querying AlarmManager.
The observed result does not establish whether an actual alarm or delivery
survived.

The scheduler requires a notification service capable of verifying durable
operating-system state before it mutates notifications for a pending restore.
After such reconciliation it re-queries pending requests and compares the
desired and canceled requests before clearing the marker. Neither Android nor
iOS currently supplies that guarantee, so production does not mutate requests,
keeps the marker, and reports reconciliation as pending. An Android emulator
run before this fail-closed guard showed that the marker survived a force-stop
near cancellation; after restart the restored and foreign requests appeared in
the plugin cache and the marker remained. Actual alarm state and delivery were
not established. With the fail-closed guard enabled, another Android run was
force-stopped around the pending-requests query. On restart the marker and
previous and foreign cached requests remained; the restored request was not
scheduled. Restore stays disabled.

Startup waits at most eight seconds by default for notification initialization
and reconciliation; `NUVORA_NOTIFICATION_STARTUP_TIMEOUT_SECONDS` configures
the bound at build time. On timeout, the original operation remains serialized
until it really finishes and cannot clear the marker. Expiration is checked
cooperatively; in-flight native calls are not canceled, and error cleanup may
still run before the queued operation finishes. The UI can start with
reconciliation pending; later synchronization remains queued behind the
unfinished operation.

The retry uses the prior mapping snapshot to identify old pending requests.
Requests whose ownership cannot be established are left untouched. Coordination
is isolate-local and is not a global lock across other processes or engines.

### GAP-005 native notification verification audit

The locked plugin is `flutter_local_notifications` 17.2.4. The following
platform classifications describe the available evidence, not a guarantee of
notification delivery. Neither platform currently enables durable
verification in `NotificationService`; the notification reconciliation
marker remains pending without verification. The current Settings flow
reports this limitation and blocks another restore while the marker remains.

* **Android: partial observation; no public per-alarm verification.** The
  plugin creates an explicit broadcast `PendingIntent` targeting
  `ScheduledNotificationReceiver`, using the notification ID as request code,
  `FLAG_UPDATE_CURRENT`, and, from API 23, `FLAG_IMMUTABLE`. Its JSON details
  are intent extras. It registers an `RTC_WAKEUP` alarm before saving the
  scheduled-notification cache with `SharedPreferences.apply()`. Cancellation
  calls `AlarmManager.cancel` with a matching token before removing the cache
  entry. Process death can therefore leave those states out of sync.
  `pendingNotificationRequests()` reads the cache, not AlarmManager.
* Android's `FLAG_NO_CREATE` can look up the matching system-held
  `PendingIntent` token if the operation, request code, intent identity, and
  identity flags match. Extras are not part of that identity. The token can
  exist without a registered alarm: creation and registration are separate,
  and canceling an alarm is not the same operation as canceling its token.
  Thus neither a non-null token nor cached payload proves an alarm, its time,
  or ownership of its contents. A null result with a mismatched identity
  proves nothing. Public `AlarmManager` APIs do not expose an arbitrary
  pending alarm lookup with its attributes; `getNextAlarmClock` is restricted
  to the next alarm-clock alarm, not the plugin's general alarms. `dumpsys`
  is a debugging observation, not an app-accessible verification contract.
* Android clears alarms on device reboot. The configured plugin boot receiver
  attempts to recreate them from its cache; an absent or stale cache and
  exact-alarm permission changes can prevent correct reconstruction. The
  receiver is not proof of success. Inexact alarms, permissions, idle policy
  and notification settings also prevent equating registration with delivery.
* **iOS: system request inspection is possible, but unvalidated here.**
  `UNUserNotificationCenter.getPendingNotificationRequests` returns the app's
  pending system requests, including identifiers, content and triggers.
  This is stronger than Android's plugin cache. However, the plugin's Dart
  pending-request result exposes ID, title, body and payload, not the native
  trigger or its date components; matching those fields alone cannot verify
  the scheduled time. Cancellation by identifier is asynchronous and must
  be rechecked. A pending request does not prove future presentation or
  delivery, and the sources consulted do not establish reboot persistence for
  every supported iOS version. No iOS native or reboot tests have been run.

A possible iOS-specific continuation is a native read-only comparison of the
request identifier, Nuvora payload, content, trigger type, date components and
repeat semantics, followed by real-device tests covering process death,
asynchronous cancellation and reboot. This remains a design, not an enabled
capability. Any incomplete response, mismatch, expiration during comparison,
or error must retain the marker. Historical IDs absent from a backup must not
be invented; old mappings plus matching Nuvora payload can identify known
requests, but ambiguous or foreign requests must not be canceled. Repeating
the operation must be idempotent and serialized until native work actually
finishes. On Android these checks cannot establish the registered alarm state
using the public APIs used by the plugin.

Host recovery tests reopen real SQLite after process termination while using
controlled notification doubles; they do not prove native alarm state.
On an isolated read-only Android API 37 emulator, an existing fixture scheduled
two plugin requests (one with a Nuvora payload and one synthetic foreign
payload) and wrote a marker. `dumpsys alarm` showed two receiver alarms and
`dumpsys activity intents` showed tokens with the fixture request codes.
After terminating the background app process, both diagnostics still showed
those entries, and a read-only SQLite copy retained the marker and reminder.
After device reboot, an initial diagnostic showed no receiver alarms or tokens
while both IDs remained in the plugin cache; a later diagnostic showed two
receiver alarms after the boot receiver started. This is a point-in-time
emulator observation, not an app-accessible verification API or proof of
delivery. Installing and starting the production entry point afterward retained
the marker and both cached IDs, reported unverifiable durable state, and did
not schedule the restored reminder. The fixture's foreign request was
synthetic within the same test app, not another app's notification.

These observations do not test `FLAG_NO_CREATE`, termination during the native
schedule or cancellation call, or a full notification delivery on Android.
Previous emulator tests observed the plugin cache and fail-closed marker
behavior, not OS delivery. Before closing GAP-005, the project still
needs a demonstrated per-platform verification and recovery contract, native
crash/reboot tests, selective ownership checks and the separate cross-process
coordination guarantees documented above. If the required Android alarm
guarantee remains unavailable, keep the notification reconciliation marker
pending; never substitute a token or cache lookup as proof of an alarm.

Platform references: [Android PendingIntent](https://developer.android.com/reference/android/app/PendingIntent),
[Android AlarmManager](https://developer.android.com/reference/android/app/AlarmManager),
[Android alarms and reboot](https://developer.android.com/develop/background-work/services/alarms),
[Apple pending requests](https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/getpendingnotificationrequests(completionhandler:)),
and [Apple selective removal](https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/removependingnotificationrequests(withidentifiers:)).

### GAP-005 convergent reconciliation assessment

The existing marker atomically snapshots the local pre-restore reminder and
occurrence mappings; restored mappings come from the backup and replace the
live mapping tables. The marker contains no separate ledger of native
operations. Reminder IDs start above the maximum reminder mapping (or at
1,000,000,000), skipping occurrence mappings and observed occupied IDs.
Occurrence IDs start above the maxima of both mapping tables and also skip
observed occupied IDs. They are stable while the mappings remain unchanged,
but are not derived from reminder IDs and may be reassigned on a collision.
Backup mappings originate on another installation and do not establish
ownership on this one. Older v2 backups without mappings do not identify their
historical notifications.

The scheduler is the only implemented in-tree caller that schedules or
cancels these notifications; the separate notification controller is a
stub. Nevertheless, the notification service exposes integer IDs to callers
without an enforced per-feature namespace. Ownership of an observed request
is checked against its `nuvora.reminder` payload and mapping. An unobserved
request cannot be classified that way: on Android the plugin pending list is
only its cache, so both a previously mapped ID and a restored or newly
allocated ID may collide with a same-app request missing from that cache.
Other Android apps have separate identities; the collision concern here is
another request in Nuvora's own notification namespace. The plugin's
individual cancellation also removes a delivered notification with that ID.
No ambiguous request may be canceled or overwritten.

For the same Android broadcast identity, individual `AlarmManager.cancel`
does not require a plugin-cache entry, and setting another alarm replaces an
existing alarm with that identity. These operations are conditionally
idempotent, not ownership checks or delivery guarantees. The plugin uses
`FLAG_UPDATE_CURRENT`, whose matching excludes extras: before canceling, it
retrieves a token with an empty intent, which can update an existing token's
extras. Repeating an operation after its trigger has fired is not an
exactly-once delivery guarantee. On iOS, adding a pending request with the
same identifier replaces it; plugin cancellation also removes delivered
notifications and pending removal is asynchronous. A return from the iOS
cancel method therefore does not itself confirm completed removal.

Persisting intent before work and replaying known, proven-owned IDs would
cover interruption before, during, or after cancellation and scheduling
only while that intent remains durable:

* Before or during cancellation, retain intent and retry only proven-owned
  IDs; a native call that has not finished keeps the operation serialized.
* After cancellation or during scheduling, retry cancellation and schedule
  again with the same proven-owned identity. An unknown ID is not a license to
  cancel or replace its request.
* After scheduling but before marker completion, replay the same operations.
  Complete only after all platform-specific, non-ambiguous completion
  conditions are met.
* After marker completion but before returning, report the completed state
  on restart only if those completion conditions actually made the result
  recoverable; no earlier native operation may still be running.

With this plugin on Android, the
native alarm is set or canceled before the cache write uses asynchronous
`SharedPreferences.apply()`. A successful method return does not confirm the
cache reached durable storage. If SQLite clears the marker and the device
reboots before that cache write persists, the boot receiver can reconstruct
stale requests or omit newly accepted ones, with no remaining retry intent.
This is a possible ordering from the implementation, not a reproduced
power-loss test. Clearing on native method completion would weaken recovery;
checking the cache or the existence of the token cannot close that gap.

Consequently, no convergent production protocol is enabled. A future design
must establish a non-colliding ownership namespace and safe legacy migration,
durable replay information through all native/cache boundaries, and a
platform-specific definition of accepted completion, then test crashes at
each boundary. Ambiguous IDs must remain untouched, and a timeout cannot
release the in-flight serialized operation. The queue is isolate-local, not
global across processes or engines. This assessment does not claim that a
successful request means the alarm survives future device conditions or that
the notification will be delivered. GAP-005 remains open.

Validation on an isolated Android API 37 emulator used a test-only entry
point, the real plugin and two synthetic requests in the test app. A
controlled malformed broadcast removed the old request from the plugin cache
without removing its alarm. Two individual cancel calls then removed the old
alarm in `dumpsys` while its `PendingIntent` token remained; the synthetic
foreign request's alarm and cache entry remained. After terminating and
restarting the app process, scheduling a new ID twice produced one matching
alarm. Another process restart and two more schedules again left one matching
alarm and the foreign alarm. The test marker remained in SQLite. This tests
native operations and interruption between them, not the restore orchestrator
or termination inside a native call; `dumpsys` is diagnostic and no
notification delivery was tested. No iOS test environment was available.

The host suite additionally uses real SQLite and notification doubles for
restart, cancellation/scheduling failures, duplicate prevention and timeout
serialization. A regression models old and restored ID collisions hidden
from the plugin cache: the marker persists across SQLite reopen and no
notification operation runs while native ownership is unverifiable. The
double is not evidence that native requests are durably verified.

References: [Android alarm replacement](https://developer.android.com/reference/android/app/AlarmManager#set(int,%20long,%20android.app.PendingIntent)),
[Android PendingIntent identity](https://developer.android.com/reference/android/app/PendingIntent),
and [Apple request identifiers](https://developer.apple.com/documentation/usernotifications/unnotificationrequest/identifier).

## Unified active database

The app opens `nuvora.db` before the provider scope. `NuvoraDatabase` owns one
connection per Dart isolate and creates the six module schemas together using
their existing creation callbacks. All six production datasources use that
connection. Startup enables and verifies `PRAGMA foreign_keys`. A single
`user_version` of 2 describes the entire unified schema. Version 2 adds the
restore notification reconciliation table; future changes must
add ordered upgrade SQL to the central callback and increment this version.
Unsupported upgrades and downgrades fail rather than silently changing the
version. The module versions below describe their standalone staging schemas
and JSON v2 metadata, not separate versions of the active database.

| Module / staging schema version | Tables and important constraints |
| --- | --- |
| Tasks / 3 | `tasks`: text primary key, required title, timestamps, completion, priority and recurrence; nullable description, due date, category and deletion date; archive defaults to zero. Three named indexes. |
| Categories / 1 | `categories`: text primary key and required name; unique case-insensitive name index. |
| Notes / 2 | `notes`: text primary key, required content, timestamps and pin state; archive defaults to zero and deletion date is nullable. One partial index. |
| Reminders / 4 | `reminders` plus `reminder_notification_ids` and `reminder_notification_occurrences`: text reminder IDs, unique integer notification IDs and composite occurrence primary key; nullable time zone and related item. Three named indexes. |
| Settings / 8 | `user_settings`: singleton integer primary key and checks for theme, accent and onboarding flag; goal, civil first-week date and onboarding IDs are nullable; stage and welcome page have defaults. |
| Analytics / 1 | `analytics_snapshots`: text primary key, unique period date, required historical metrics and checks on ranges and totals. |

No SQL foreign keys or triggers are created by the current module schemas.
`tasks.category_id` and `reminders.related_item_id` are logical relationships,
not database-enforced foreign keys; enabling the pragma alone does not add
them. The reminder notification tables contain persisted data that is not
part of the ordinary reminder table.

The app is not yet published and no user data needs importing. Old module
files are neither opened nor deleted, and their data is not migrated. Staging
still uses separate temporary databases with module-specific schema callbacks;
it never replaces the active database. The shared connection is retained for
the isolate's lifetime. Its explicit close drains this isolate's registered
operations; it cannot drain another isolate or process.

Datasource path/factory overrides and `NuvoraDatabase.forTesting` exist for
desktop Flutter tests only. They are rejected on Android/iOS, in profile or
release builds, and when `FLUTTER_TEST` is not `true`. Normal callers therefore
use the shared database, while isolated staging keeps its existing dedicated
factory. The test environment flag is not an access-control boundary; arbitrary
code, other isolates, and other processes can still open SQLite independently
and bypass the isolate-local gate.
The negative configuration check runs separately using
`test/support/database_configuration_guard_worker.dart` with `FLUTTER_TEST`
set to `false`; it is not part of the ordinary test discovery.

The host schema test compares fresh standalone and combined `sqlite_master`
definitions, columns, foreign keys, and named and automatic indexes. A separate
test exercises the production shared-opening path, persistence, transaction
rollback across modules and JSON export.

### Historical locking experiment

An isolated native experiment ran on an Android emulator with separate OS
processes and system SQLite 3.50.6. Its six disposable source databases were
created from the actual fresh-schema callbacks, populated with synthetic rows,
and copied for each scenario. Three used WAL and three used DELETE journals.
The experiment did not use the Flutter SQLite plugin or real user databases.

- A writer holding `BEGIN IMMEDIATE` caused another process to time out; when
  released during a longer busy timeout, the waiting transaction succeeded.
  The migrator then held write transactions on all six sources at once, in a
  fixed order. Existing and newly opened connections in other processes got
  `SQLITE_BUSY` when attempting writes to each source.
- While those locks remained held, a separate destination transaction copied
  all eight tables using read-only attached source connections, inserted a
  completion marker, and committed. Bidirectional row comparisons and counts
  matched. Once all locks were held the source values were stable, but a source
  not yet locked could still change during acquisition. The experiment did
  not establish that in-flight logical operations spanning databases drain
  before copying or that their application-level invariants hold.
- After the locks were released, the connection opened before migration
  successfully changed the old Tasks file; the copied destination retained
  the previous value. The locks therefore prevent writes only while held, not
  after publication. A fixed lock order only helps participating processes that
  follow it; it cannot force an independently opened old connection to stop.
- Killing the migrator after three source locks, or after the simulated copy
  but before its destination commit, released its locks. In the latter case,
  the destination reopened without copied rows or a completion marker; a
  retry copied the rows once and recognized the marker on another attempt.
  Following both interruption scenarios, the six source main files were
  byte-identical to their fixture copies after connections closed. This does
  not establish power-loss durability, production crash recovery, or behavior
  for all possible WAL/SHM states; opening writable sources can create
  SQLite sidecar files. `BEGIN IMMEDIATE` itself requires writable connections.

This historical experiment does not validate the current Flutter plugin
integration or justify importing legacy files. No such import is implemented.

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

GAP-005B4D has not established that coordination. Maintenance `exit` releases
the isolate-local gate asynchronously after the active maintenance operation
drains. Nested operations entered through the gate and SQL started through a
scope remain counted after their parent's callback ends. Arbitrary unregistered
Futures are not counted: they can continue after maintenance starts, although a
later gate entry waits and an expired SQL scope rejects access. An external
authorization would have to remain valid until registered operations drain.
Releasing an OS lock after process termination would not establish database
consistency.
The notification background engine and iOS have not been integrated into or
validated against a native SQLite coordination protocol.

GAP-005B4D2 remains pending: neither startup nor datasource access checks a
global authorization, and the notification background engine has no shared
SQLite coordinator. Staging normally uses temporary directories under
`nuvora_restore_staging` and in-memory reference databases, but its FFI
connections do not participate in a global protocol. An independently opened
connection can still bypass the local gate.

A global implementation must establish ownership and drain protected work
across isolates, engines and cooperative processes, fail closed on uncertain
authorization, and distinguish an interrupted maintenance operation from a
successful exit even after the OS releases its lock. None of those global
guarantees has been implemented or verified in Nuvora. Android needs
integration tests against the actual datasources; iOS also needs a native
implementation and validation on macOS/Xcode. No global maintenance or
recovery capability is available.

The recommended release scope for GAP-005 is JSON export, validation and
isolated staging only; full restore and interrupted-restore recovery are not
offered. Closing GAP-005 on that basis requires accepting this reduced scope,
not claiming that global coordination or recovery is complete. The export is
not an atomic or directly restorable backup, and validation cannot establish
cross-dataset point-in-time consistency or authenticity. Its ordinary reads
may cause the normal lazy database opening, creation or migration. Staging
validates separate temporary databases; it does not restore active ones.

Restricting restore to startup or a paused UI is insufficient by itself:
other isolates, engines or processes could still access SQLite. A cooperative
native lock could be part of a future restore design, but it would also need
complete participant coverage and durable handling of interrupted work. Those
properties are not provided by the current application, and iOS has not
been validated.

The JSON export uses format `nuvora-data-export`, version 2. It includes
tasks, categories, notes, reminders, all persisted settings and onboarding
progress, and historical Insights snapshots; archived and logically deleted
records are included. Metadata identifies the backup, installed app version,
creation time, logical dataset schema versions and record counts (settings
counts as one logical record). These versions are not the unified database's
`user_version`. Categories currently store only an ID and a name.
Analytics period dates and first-week dates are civil dates, while event
timestamps are UTC. Modules are read sequentially, not as a single
transactional snapshot: concurrent changes may yield an inconsistent
export, which validation rejects when an invalid reference is detected.

The central validator checks the format, required fields and datasets, size
(20 MiB), counts (100,000 records per dataset), supported schema versions,
types, timestamps, enum values, IDs and cross-dataset references. Reserved
onboarding IDs may legitimately reference entities not yet created. A reminder
link may identify either a task or a note: the current UI permits its type to
differ from the linked entity, and the scheduler resolves both. The
format has no checksum or authenticity signature; structural validation does
not detect all valid-looking modifications. Current v2 exports add the optional
`data.notificationMappings` object: `reminders` contains `reminderId` and
`notificationId`; `occurrences` additionally contains integer
`occurrenceAtMillis`. Both lists are validated and staged, and a notification
ID cannot occur in both lists. Older v2 documents without this object remain
readable, but their mappings are unknown rather than known to be empty. Older
readers ignore the extension and cannot preserve its mappings. IDs are
device-specific and must not be blindly reused on restore.

Version 1 has five datasets and omits Analytics and detailed onboarding
progress. Validation identifies these omissions without inventing values.
A future restore must explicitly warn that v1 replaces Analytics with an
empty history and request a decision about the missing onboarding progress.

`BackupRestoreStagingService` builds the six current schemas in a private,
uniquely named directory without opening or modifying the active database.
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
database handles. It exposes notification mappings separately from the six
datasets, permits one read at a time, waits for started
reads before releasing its lease, and rejects use outside its callback zone
or after the callback ends.
A callback or read failure retains the lease; uncertain connection or file
ownership retains the files. Stale leases and uncertain remnants are not
automatically removed; a future recovery protocol must resolve them. As with
other in-process APIs, code that independently accesses private filesystem
paths bypasses these protections. This is not a restore or a cross-database
journal.

Nuvora cannot restore this JSON. The shared database permits a future
cross-module SQLite transaction, but this alone does not coordinate other
engines, external notification side effects or recovery after replacement.
A safe restore must validate data, coordinate all relevant connections and
writers, reconcile notifications and establish interruption recovery.
The current export is not a reliable rollback snapshot, so neither rollback
nor an automatic pre-restore backup is currently provided.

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

**Purpose:** Provides scoped access to the shared connection and module schema hooks.

**What it provides:**
- `withDatabase`: gate-protected access to the shared connection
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
  
  SQLiteRemindersDataSource();

  @override
  String get databaseName => NuvoraDatabase.filename;
  
  @override
  int get databaseVersion => 1;
  
  @override
  String get tableName => 'reminders';

  @override
  Future<void> onCreateSchema(SqliteSchemaExecutor db, int version) async {
    // Schema definition here
    await db.execute('''
      CREATE TABLE $tableName (
        id TEXT PRIMARY KEY,
        ...
      )
    ''');
  }

  @override
  Future<void> onUpgradeSchema(SqliteSchemaExecutor db, int oldVersion, int newVersion) async {
    // Migration logic here
  }

  // CRUD operations below
  @override
  Future<List<Reminder>> getReminders() => withDatabase((database) async {
    final rows = await database.query(tableName);
    return rows.map(_reminderFromMap).toList();
  });
  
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

