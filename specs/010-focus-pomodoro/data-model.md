# Data Model: Focus (Pomodoro)

Design date: 2026-11-24. This document lists planned names and fields; no schema has been applied yet. The decisions behind it are in [research.md](research.md).

## Vocabulary and identity

- **FocusMode**: `focus`, `shortBreak` or `longBreak` (stored as `focus`, `short_break`, `long_break`).
- **FocusPreset**: `p25_5` (25 / 5 / 15), `p50_10` (50 / 10 / 20) or `custom` (the lengths after a nudge). Default `p25_5`.
- **FocusLengths**: three whole-minute lengths, one per mode, each 1–180.
- **FocusTimerStatus**: `idle`, `running` or `paused`. "Completed" is not a stored status: completion is a transition that records the session and moves to the next mode, idle (see State transitions).
- **Session ID**: a random UUIDv4 created on the device when a focus run starts from idle. It never changes and is never reused. It is also the `source_id` of the session's XP award.
- **Operation ID**: a random UUIDv4 created with the outbox row in the completion transaction; one per session, stable across retries.
- **LocalDate**: a strict Gregorian `YYYY-MM-DD`, the device's civil date at the instant the session completed.
- **Timestamps**: UTC with microsecond precision, stored as ISO-8601 text locally (as the 009 tables do) and as `timestamptz` remotely. The owner is part of every key and is never inferred from an ID.

## Domain values (pure Dart, `lib/features/focus/domain/`)

### FocusTimer (the timer value)

| Field | Type | Rule |
|---|---|---|
| mode | FocusMode | |
| preset | FocusPreset | `custom` after any nudge |
| lengths | FocusLengths | each 1–180 minutes |
| status | FocusTimerStatus | |
| plannedEndUtc | DateTime? | set only when `running` |
| remaining | Duration? | set when `idle` or `paused`; 0 < remaining ≤ length of the mode; `idle` means remaining = the full length |
| sessionId | String? | set only for `focus` when `running` or `paused` |
| taskLink | FocusTaskLink? | the linked task ID and title snapshot; kept across modes until changed |

Derived: `remainingAt(now)` (running: `plannedEndUtc − now`, floored at 0), `progressAt(now)` (elapsed ÷ length), `isDue(now)` (running and `now ≥ plannedEndUtc`), `canNudge(+1 / −1)`.

### FocusTaskLink

| Field | Type | Rule |
|---|---|---|
| taskId | String | a Task ID of the same owner |
| titleSnapshot | String | trimmed, non-blank, at most 2000 code points |

### Completed focus session (`FocusSession`)

| Field | Type | Rule |
|---|---|---|
| accountId | String | the owner |
| sessionId | String | UUID |
| durationMinutes | int | 1–180; the focus length at completion |
| taskId, taskTitle | String? | both present or both absent; title 1–2000 code points after trimming |
| completedAtUtc | DateTime (UTC) | the planned end of the run |
| localDate | String | `YYYY-MM-DD`, equal to the civil date of `completedAtUtc + localOffsetMinutes` |
| localOffsetMinutes | int | −1080…1080; the device's UTC offset at `completedAtUtc` |

Read-only once created (FR-012). Its XP is not a field of the session: it is the `focus_done` award with `source_id = sessionId` in the shared ledger (0 when no award row exists yet).

### XP rule (`focus_xp.dart`)

- `kFocusDoneAwardSource = 'focus_done'` (in `lib/features/xp/domain/xp_award.dart`, next to the other sources).
- `kFocusDailyXpCap = 120`.
- `focusSessionXp(minutes) = max(5, (6 × minutes + 5) ~/ 10)`: 1 → 5, 25 → 15, 50 → 30, 180 → 108.
- `cappedFocusXp(minutes, alreadyAwardedToday) = min(focusSessionXp(minutes), max(0, 120 − alreadyAwardedToday))`.
- `XpAward` accepts `focus_done` with an amount of 0–108; `XpAward.fromStored` accepts the source.

## Device state (not account data, never synced)

Kept in the existing encrypted `foundation_preferences` table through `LocalStorePort`. No schema change.

| Key | Value | Default |
|---|---|---|
| `focus.timer.v1` | JSON, below | absent: idle focus on `p25_5` |
| `focus.chime_muted` | `true` / `false` | `false` (sound on) |
| `focus.floating_timer` | `true` / `false` | `false` (FR-023) |
| `focus.notifications.asked` | `true` once the permission prompt was shown | absent |

`focus.timer.v1`:

```json
{
  "v": 1,
  "owner": "<account or preview owner id>",
  "mode": "focus | short_break | long_break",
  "preset": "p25_5 | p50_10 | custom",
  "lengths": {"focus": 25, "short_break": 5, "long_break": 15},
  "status": "idle | running | paused",
  "planned_end_utc": "2026-11-24T10:25:00.000000Z",
  "remaining_ms": 900000,
  "session_id": "<uuid or null>",
  "task": {"id": "<task id>", "title": "<snapshot>"}
}
```

- `planned_end_utc` only when running; `remaining_ms` only when idle or paused; `session_id` only for a focus run that is running or paused; `task` may be null.
- A value with another `owner`, an unknown `v`, or any field outside its rule is discarded (the timer starts idle); nothing is recorded from it.
- Saving an empty string clears the key (the store has no delete).

## Encrypted local schema v12 (additive on v11)

### focus_sessions

| Column | Type | Constraint / purpose |
|---|---|---|
| account_id | TEXT | composite primary key with `session_id` |
| session_id | TEXT | UUID |
| duration_minutes | INTEGER | 1–180 |
| task_id | TEXT NULL | with `task_title` |
| task_title | TEXT NULL | with `task_id`; ≤ 2000 code points |
| completed_at | TEXT | UTC ISO-8601, microseconds |
| local_date | TEXT | `YYYY-MM-DD` |
| local_offset_minutes | INTEGER | −1080…1080 |

- **Indexes**: `focus_sessions_owner_completed` on `(account_id, completed_at, session_id)` for the history (newest first, keyset pages) and the inbound reader; `focus_sessions_owner_day` on `(account_id, local_date)` for today's totals and the cap.
- The field rules are enforced by the domain constructor and mirrored by 0018's checks. Drift has no check constraints here, as in the 009 tables.
- **There is no update or delete path.** The only writers are the completion transaction and the inbound reader, both `INSERT OR IGNORE`.
- **Acknowledgement** is tracked by the outbox row, as for other entities; the session row has no sync columns.

### Completion transaction (`DriftFocusUnitOfWork.commit`)

In one Drift transaction:
1. Re-check the owner against the request.
2. `INSERT OR IGNORE` the session row. If nothing was inserted (already recorded), skip to step 5.
3. Read `alreadyAwardedToday` = the sum of `xp_awards.amount` with `source = 'focus_done'` whose `source_id` is a session of the owner with the same `local_date`; insert the provisional award `XpAward(focus_done, sessionId, cappedFocusXp(...), awardedAt = completedAt)` through `SharedAwardLedgerPort.insertSharedOnce`.
4. Append one `pending_changes` row: entity type `focus_session`, entity ID = session ID, kind `create`, the new operation ID, `versionTimestamp = completedAt`, `baseUpdatedAt = null`, and the payload in [contracts/focus-sync.md](contracts/focus-sync.md).
5. Write the next timer state to `focus.timer.v1`.

The result is `recorded(xp)` or `alreadyRecorded(xp)`, with the session's current award amount.

### Reused tables

- **pending_changes**: entity type `focus_session`, kind `create` only.
- **xp_awards**: source `focus_done`, `source_id` = session ID, amount 0–108. Provisional rows are replaced once by the canonical award (`applyRemoteSharedAward`).
- **foundation_preferences**: the device keys above.
- **conflict_records**: not used by Focus (research R6).
- **The migration journal and its rollback behavior** are reused.

## Remote schema, migration 0018

### `public.focus_sessions`

| Column | Type | Check |
|---|---|---|
| owner | uuid | `references auth.users(id) on delete cascade` |
| session_id | uuid | |
| local_date | date | |
| duration_minutes | integer | `between 1 and 180` |
| task_id | uuid null | |
| task_title | text null | `(task_id is null) = (task_title is null)`; `char_length(btrim(task_title)) between 1 and 2000` |
| completed_at | timestamptz | `local_date = (completed_at at time zone 'UTC' + local_offset_minutes * interval '1 minute')::date` |
| local_offset_minutes | integer | `between -1080 and 1080` |
| received_at | timestamptz | `default now()`; server bookkeeping, not part of the session's content |

- Primary key `(owner, session_id)`. Index `(owner, local_date)` for the cap; the primary key serves the keyset reader.
- RLS on; `select` for `authenticated` where `owner = (select auth.uid())`; no direct insert, update or delete for any client role.

### `public.focus_operation_receipts`

`(owner, operation_id)` primary key, `session_id`, `request_fingerprint`, `outcome jsonb`, `applied_at`. RLS on, no client grants; only the RPC writes and reads it.

### `public.xp_awards` (reused)

New source `focus_done`, `source_id` = session ID, amount computed by the RPC (0–108). Insert-only, `on conflict do nothing`.

### Functions

- `focus_session_xp_v1(p_minutes integer) returns integer`, immutable: `greatest(5, (6 * p_minutes + 5) / 10)`.
- `apply_focus_session_v1(...)`, `security definer`, empty `search_path`: see [contracts/focus-sync.md](contracts/focus-sync.md).

## Derived and memory-only values

- **FocusTotals** (FR-018): `sessions` = the count of the owner's sessions; `minutes` = the sum of `duration_minutes`; `xp` = the sum of the owner's `focus_done` awards. Computed by one aggregate query, never stored.
- **FocusHistoryEntry** (FR-017): the session plus its award amount (a left join on the ledger), newest first by `completed_at` then `session_id`, read in pages of 50 as the list scrolls.
- **FocusDay** (the overview, FR-022): today's `sessions` and `minutes` for the device's current local date.
- **OverviewFocus**: `FocusDay` plus an optional live timer (mode, status, planned end or remaining). Read-only; the overview never stores it.

## State transitions

For every mode, `idle(full length)` is the start state.

| From | Event | To | Side effects |
|---|---|---|---|
| idle | start | running (planned end = now + remaining) | focus: new session ID; first start on the device: permission prompt; schedule the notification |
| running | pause | paused (remaining = planned end − now) | cancel the notification |
| paused | resume | running (planned end = now + remaining) | reschedule the notification |
| running / paused | nudge ±1 | same status; length and remaining ±1 min (planned end ±1 min when running); preset `custom` | running: reschedule the notification |
| idle | nudge ±1 | idle, length ±1 min; preset `custom` | none |
| running / paused | reset | idle (full length of the mode) | drop the session ID; cancel the notification; nothing recorded |
| any | skip | focus → short break, idle; break → focus, idle | drop the session ID; cancel the notification; nothing recorded |
| any | select mode or preset | the chosen mode, idle (full length) | as reset |
| any | link / unlink task | unchanged | none (the link is kept in the state) |
| focus running, end reached | complete | short break, idle | the completion transaction (session, award, outbox); the chime if live and unmuted; on Android and Windows, remove the shown notification if the app is in the foreground |
| break running, end reached | complete | focus, idle | nothing recorded; the chime if live and unmuted |
| any | sign-out / account switch | state discarded | cancel the notification; nothing recorded |

- "End reached" is evaluated by the end timer, on resume and on restore. A focus run found due at restore completes at its planned end (research R4).
- A long break is reached only by the user selecting it (FR-006).

## Migration integrity

- Upgrade every real historical local schema (v1…v11) to v12. All existing Task, Habit, Map, Prayer, Adhkar, Qiyam and My Adhkar rows, the XP ledger, the outbox, conflicts and preferences are preserved.
- A deliberately failed v12 step leaves the v11 database readable through the journal and recovery path.
- Test a fresh v12 database, each historical path, a restart after the upgrade and the failure/recovery case (`test/unit/core/data/local/focus_migration_test.dart`).
- 0018 is additive on 0017; `supabase db reset` on the local stack applies 0001…0018 in order.
