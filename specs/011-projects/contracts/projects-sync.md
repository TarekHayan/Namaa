# Contract: sync

## Sending

- Entity types `project` and `project_item` in `EntityDispatchRouter`, sent by one
  `SupabaseProjectSyncAdapter` to
  `apply_project_change_v1(p_entity_type, p_id, p_payload, p_operation_id, p_updated_at, p_kind, p_base_updated_at)`.
- Owner comes from `auth.uid()`. The payload's owner, id and times must match the arguments.
- The same operation with the same content returns the stored receipt; with other content it is
  rejected (`22023`).
- The newest `updated_at` wins. When the base version and the content both differ, the losing version
  is returned, and the client keeps it as a visible conflict record.
- An item's `kind` and `projectId` cannot change.

## Order, and what it does not promise

Checked in `synchronization_coordinator.dart` and `drift_local_store.dart` on 2026-12-13:
- The engine sends rows by `createdAt` only, so rows of one action can tie.
- After a recoverable failure it blocks later rows of the same entity and **goes on** with others.

So:
- One action queues tasks, items, project, then map records, and the read of pending rows gains a
  second sort key (insertion order). This makes the usual case arrive in order.
- Nothing may depend on that order for correctness. The server accepts an item without its project,
  and the tree shows an item without its branch at the top level.
- The two-pass rule (research R7) covers a half-sent action. If the missing half arrives after a
  repair, it meets the same ids, so the ordinary newest-wins and conflict rules apply and nothing is
  duplicated.

## Receiving

- `ProjectSyncService` follows `MapSyncService`: outbox first, then one complete owner snapshot, with
  a session check after every wait.
- A pass reads projects, maps, project items, then tasks. `LinkedPairReconciler` runs
  only when all four were read completely in that pass. `DetachTaskLinks` also runs at start.

## pgTAP

- `projects_account_isolation_test.sql`
- `projects_operation_integrity_test.sql`
- `projects_conflict_integrity_test.sql`
- `project_task_xp_integrity_test.sql`: a placed, undated task through the unchanged task RPC earns
  20 once, also after delete, restore and reopen.

Pushing 0019 to staging needs the owner's approval. Production is not touched.
