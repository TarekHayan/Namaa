# Focus synchronization and reward contract

References: [model](../data-model.md), [research](../research.md) R5–R7. The planned migration is `supabase/migrations/0018_focus_sessions.sql`. Each rule follows [008 prayer-sync](../../008-prayer-experience/contracts/prayer-sync.md) and [009 adhkar-qiyam-sync](../../009-adhkar-qiyam/contracts/adhkar-qiyam-sync.md) unless it is stated differently here. The main difference: a Focus session is immutable and has a single writer, so there is no base version, no newest-wins and no conflict table.

## Outbox operation

| Field | Value |
|---|---|
| entity_type | `focus_session` (`kFocusSessionEntityType` in `entity_dispatch_router.dart`) |
| entity_id | the session ID |
| kind | `create` (the only kind) |
| operation_id | UUIDv4, created in the completion transaction |
| version_timestamp | `completed_at` |
| base_updated_at | null |

Payload (`serialized_change`):

```json
{
  "session_id": "<uuid>",
  "local_date": "2026-11-24",
  "duration_minutes": 25,
  "task_id": "<uuid or null>",
  "task_title": "<text or null>",
  "completed_at": "2026-11-24T10:25:00.000000Z",
  "local_offset_minutes": 120
}
```

The payload never carries an owner or an XP amount.

## RPC `apply_focus_session_v1`

| Parameter | Type / rule |
|---|---|
| p_session_id | uuid; required. |
| p_local_date | date; required; rejected if it is more than 2 days after the server's current UTC date. |
| p_duration_minutes | integer; 1–180. |
| p_task_id | uuid or null. |
| p_task_title | text or null; present exactly when `p_task_id` is; 1–2000 code points after trimming. |
| p_completed_at | timestamptz; required; its civil date at `p_local_offset_minutes` must equal `p_local_date`. |
| p_local_offset_minutes | integer; −1080…1080. |
| p_operation_id | text; non-blank, ≤ 128 characters; stable across retries. |

`security definer`, `set search_path = ''`, fully qualified SQL. `execute` is granted to `authenticated` only; revoked from `public` and `anon`.

### Transaction

1. **Authenticate.** `auth.uid()` must be non-null (`42501` otherwise).
2. **Validate** every parameter (`22023` "Invalid Focus session operation", or "Focus session outside its day" for the date rules). No side effect on rejection.
3. **Fingerprint** = `md5` of the canonical text of every semantic parameter (session ID, date, minutes, task ID, task title's sha256, completed-at in microseconds, offset).
4. **Operation lock and receipt.** `pg_advisory_xact_lock(hash(owner ':focus-op:' operation_id))`, then read `focus_operation_receipts`:
   - the same fingerprint: return the stored outcome with `"replayed": true`;
   - a different fingerprint: reject (`22023` "Focus operation ID reused with different content"), no side effect.
5. **Session lock**, `hash(owner ':focus-session:' session_id)`, then read the session:
   - **absent**: continue;
   - **present with identical content**: skip to step 7 (convergence; the stored award is returned);
   - **present with different content**: reject (`22023` "Focus session identity reused with different content"), no side effect.
6. **Day lock**, `hash(owner ':focus-day:' local_date)`, then:
   1. insert the session row;
   2. `v_used := coalesce(sum(a.amount), 0)` over `xp_awards a join focus_sessions s on (s.owner, s.session_id) = (a.owner, a.source_id)` where `a.owner = v_owner`, `a.source = 'focus_done'`, `s.local_date = p_local_date` and `s.session_id <> p_session_id`;
   3. `v_amount := least(public.focus_session_xp_v1(p_duration_minutes), greatest(0, 120 − v_used))`;
   4. `insert into xp_awards(owner, 'focus_done', p_session_id, v_amount, p_completed_at) on conflict do nothing`.
7. **Read the award** for `(owner, 'focus_done', p_session_id)`.
8. **Write the receipt** with the outcome and return it. The session, the award and the receipt commit together.

Locks are always taken in the order operation → session → day, so concurrent calls cannot deadlock.

### Response

```json
{
  "operation_id": "...",
  "session_id": "...",
  "session": { "session_id": "...", "local_date": "...", "duration_minutes": 25, "task_id": null,
               "task_title": null, "completed_at": "...", "local_offset_minutes": 120 },
  "canonical_award": { "source": "focus_done", "source_id": "...", "amount": 15, "awarded_at": "..." },
  "replayed": false
}
```

`canonical_award` is always present after a successful call (the amount may be 0).

### Error handling on the device

| Server result | Device action |
|---|---|
| success or `replayed` | settle (below), then `DispatchAcknowledged` |
| any error (network, timeout, 5xx, `42501`, `22023`) | a recoverable `AppFailure` (`focus.sync.failed`), as the Qiyam adapter returns: the coordinator puts the operation back to pending with its attempt count and failure summary, and it is never acknowledged |

A `22023` can only come from a client defect (the device validates the same rules before it records), so no new outbox state is added for it; its failure summary stays visible through the existing sync status.

`obtainRemoteVersion(focus_session, sessionId)` reads the owner's row from `focus_sessions` (RLS `select`) and returns it with `versionTimestamp = completed_at`, as the Qiyam adapter does for a night.

## Local finalization (settlement)

`SupabaseFocusSyncAdapter` (`lib/features/focus/data/`) maps the outbox row onto the RPC through `SupabaseFocusGateway`, then, in one repository transaction:
1. replaces the provisional award with `canonical_award` (`applyRemoteSharedAward`, once; a lower canonical amount replaces the provisional one, research R5);
2. `INSERT OR IGNORE`s the returned session (a no-op on the creating device).

Only then does it return `DispatchAcknowledged`. If the local step fails, the operation stays pending.

## Inbound reader

`SupabaseFocusReader` + `FocusInboundSynchronizer`, owner-scoped, keyset pages (bounded per pass), restarting the pass from the start of the range, as the Qiyam reader does:
- `focus_sessions` ordered by `session_id`; each is `INSERT OR IGNORE`d. A local row with the same ID and different content is left unchanged and counted as an integrity warning (it cannot happen through the RPC);
- `xp_awards` with `source = 'focus_done'` ordered by `source_id`; each replaces the local award for that key.

No catalog or conflict table is read.

## Grants and RLS

- `focus_sessions`: RLS on; `grant select to authenticated`; policy `owner = (select auth.uid())`; no insert, update or delete grant to any client role.
- `focus_operation_receipts`: RLS on; no grant to `public`, `anon` or `authenticated`.
- `focus_session_xp_v1`, `apply_focus_session_v1`: `execute` to `authenticated` only.
- `xp_awards`: unchanged (owner `select` only).

## Required proofs (pgTAP and integration)

pgTAP files under `supabase/tests/`, run by `supabase test db` on the local stack only:

- **`focus_account_isolation_test.sql`**
  - Anonymous callers cannot execute the RPC or read either table.
  - User B cannot read A's sessions, receipts or Focus awards, and cannot write a session for A (the owner always comes from `auth.uid()`).
  - No client role can insert, update or delete `focus_sessions` directly.
- **`focus_operation_integrity_test.sql`**
  - Malformed input is rejected with no rows written: duration 0 and 181, a task ID without a title and the reverse, a blank or over-2000 title, a date more than 2 days ahead, a `local_date` that does not match `completed_at` and the offset, an offset outside ±1080, a blank or over-128 operation ID.
  - An exact replay returns the same outcome with `replayed = true` and writes nothing new.
  - A reused operation ID with different content is rejected with no side effect.
  - A lost acknowledgement (the same operation sent again after commit) converges to one session and one award.
- **`focus_conflict_integrity_test.sql`** (immutable identity)
  - The same session ID under a new operation ID with identical content converges (one row, one award).
  - The same session ID with different content (another length, title or date) is rejected; the stored row and award are unchanged.
  - Sessions from two devices (different IDs, same day) both exist after sync, with no duplicate and no conflict row anywhere.
- **`focus_xp_integrity_test.sql`**
  - The amount vectors: 1 → 5, 2 → 5, 25 → 15, 50 → 30, 180 → 108, shared with the Dart tests.
  - Eight 25-minute sessions on one day give 120; the ninth gives 0 and is still stored; the next day starts again from 0.
  - A 50-minute session after 100 XP gives 20 (partial).
  - Concurrency: two sessions of the same day applied at the same time never exceed 120 in total.
  - Replays never insert a second award or change an amount; awards are never updated or deleted.
  - Existing Task, Prayer, Adhkar and Qiyam awards are unchanged and are not counted in the Focus cap.

Dart and integration proofs:
- The dispatcher: settlement replaces the provisional award once; a failure before settlement leaves the operation pending; a rejected (`22023`) operation is never acknowledged.
- The inbound reader: page restarts, duplicate pages and a session that arrives before its award.
- Two devices offline (integration, local stack): each completes sessions on the same day passing the cap together; after sync both show the same sessions, the same per-session XP and a day total of 120.
