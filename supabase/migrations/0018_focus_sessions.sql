-- 010 Focus (Pomodoro): completed focus sessions and their XP
-- (specs/010-focus-pomodoro/contracts/focus-sync.md).
--
-- A session is immutable and has one writer, so there is no base version, no
-- newest-wins rule and no conflict table. The same session ID with identical
-- content converges; different content is rejected. This file is the XP
-- authority: it computes the amount and the cap of 120 XP per local date
-- under a per-day lock, and awards are insert-only. Additive on
-- 0017_my_adhkar.sql; xp_awards is reused unchanged.
begin;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.focus_sessions (
  owner uuid not null references auth.users(id) on delete cascade,
  session_id uuid not null,
  local_date date not null,
  duration_minutes integer not null check (duration_minutes between 1 and 180),
  task_id uuid,
  task_title text,
  completed_at timestamptz not null,
  local_offset_minutes integer not null
    check (local_offset_minutes between -1080 and 1080),
  -- Server bookkeeping; not part of the session's content.
  received_at timestamptz not null default pg_catalog.now(),
  primary key (owner,session_id),
  check ((task_id is null) = (task_title is null)),
  check (task_title is null
    or pg_catalog.char_length(pg_catalog.btrim(task_title)) between 1 and 2000),
  check (local_date = (completed_at at time zone 'UTC'
    + local_offset_minutes * interval '1 minute')::date)
);
-- The daily cap; the primary key serves the inbound reader.
create index focus_sessions_owner_day_idx
  on public.focus_sessions(owner,local_date);

create table public.focus_operation_receipts (
  owner uuid not null references auth.users(id) on delete cascade,
  operation_id text not null check (pg_catalog.btrim(operation_id) <> ''),
  session_id uuid not null,
  request_fingerprint text not null,
  outcome jsonb not null,
  applied_at timestamptz not null default pg_catalog.now(),
  primary key (owner,operation_id)
);

-- ---------------------------------------------------------------------------
-- RLS and grants: owners read their sessions; only the RPC writes
-- ---------------------------------------------------------------------------

alter table public.focus_sessions enable row level security;
alter table public.focus_operation_receipts enable row level security;

revoke all on public.focus_sessions from public,anon,authenticated;
revoke all on public.focus_operation_receipts from public,anon,authenticated;

grant select on public.focus_sessions to authenticated;
create policy focus_sessions_owner_select on public.focus_sessions
  for select to authenticated using (owner = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- XP amount, before the daily cap. The device uses the same integer rule;
-- test/fixtures/focus/xp_vectors.json holds the shared test values.
-- ---------------------------------------------------------------------------

create function public.focus_session_xp_v1(p_minutes integer)
returns integer language sql immutable security invoker set search_path = '' as $$
  select greatest(5,(6 * p_minutes + 5) / 10);
$$;

-- ---------------------------------------------------------------------------
-- apply_focus_session_v1
-- ---------------------------------------------------------------------------

create function public.apply_focus_session_v1(
  p_session_id uuid,p_local_date date,p_duration_minutes integer,
  p_task_id uuid,p_task_title text,p_completed_at timestamptz,
  p_local_offset_minutes integer,p_operation_id text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_request_fingerprint text;
  v_receipt public.focus_operation_receipts%rowtype;
  v_session public.focus_sessions%rowtype;
  v_used integer;
  v_award public.xp_awards%rowtype;
  v_outcome jsonb;
begin
  if v_owner is null then
    raise exception using errcode='42501',message='Not authenticated';
  end if;
  if p_session_id is null or p_local_date is null
    or p_duration_minutes is null
    or p_duration_minutes not between 1 and 180
    or (p_task_id is null) <> (p_task_title is null)
    or (p_task_title is not null
      and pg_catalog.char_length(pg_catalog.btrim(p_task_title))
        not between 1 and 2000)
    or p_completed_at is null
    or p_local_offset_minutes is null
    or p_local_offset_minutes not between -1080 and 1080
    or p_operation_id is null or pg_catalog.btrim(p_operation_id) = ''
    or pg_catalog.length(p_operation_id) > 128 then
    raise exception using errcode='22023',
      message='Invalid Focus session operation';
  end if;
  -- Past days may arrive late because of offline use. A date more than two
  -- days ahead, or one that is not the civil date of the completion time at
  -- the given offset, is rejected.
  if not pg_catalog.isfinite(p_completed_at)
    or p_local_date > (pg_catalog.now() at time zone 'UTC')::date + 2
    or p_local_date <> (p_completed_at at time zone 'UTC'
      + p_local_offset_minutes * interval '1 minute')::date then
    raise exception using errcode='22023',
      message='Focus session outside its day';
  end if;

  -- Every semantic parameter; the title enters only as its hash.
  v_request_fingerprint := pg_catalog.md5(p_session_id::text
    || '|' || pg_catalog.to_char(p_local_date,'YYYY-MM-DD')
    || '|' || p_duration_minutes::text
    || '|' || coalesce(p_task_id::text,'null')
    || '|' || coalesce(pg_catalog.encode(
      extensions.digest(p_task_title,'sha256'),'hex'),'null')
    || '|' || (extract(epoch from p_completed_at) * 1000000)::bigint::text
    || '|' || p_local_offset_minutes::text);

  -- Locks are always taken in the order operation, session, day, so
  -- concurrent calls cannot deadlock.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      v_owner::text || ':focus-op:' || p_operation_id,0));
  select * into v_receipt from public.focus_operation_receipts r
    where r.owner=v_owner and r.operation_id=p_operation_id;
  if found then
    if v_receipt.request_fingerprint <> v_request_fingerprint then
      raise exception using errcode='22023',
        message='Focus operation ID reused with different content';
    end if;
    return v_receipt.outcome || '{"replayed":true}'::jsonb;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      v_owner::text || ':focus-session:' || p_session_id::text,0));
  select * into v_session from public.focus_sessions s
    where s.owner=v_owner and s.session_id=p_session_id;
  if found then
    if v_session.local_date <> p_local_date
      or v_session.duration_minutes <> p_duration_minutes
      or v_session.task_id is distinct from p_task_id
      or v_session.task_title is distinct from p_task_title
      or v_session.completed_at <> p_completed_at
      or v_session.local_offset_minutes <> p_local_offset_minutes then
      raise exception using errcode='22023',
        message='Focus session identity reused with different content';
    end if;
    -- Identical content converges: its stored award is returned below.
  else
    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(v_owner::text || ':focus-day:'
        || pg_catalog.to_char(p_local_date,'YYYY-MM-DD'),0));
    insert into public.focus_sessions(owner,session_id,local_date,
      duration_minutes,task_id,task_title,completed_at,local_offset_minutes)
    values(v_owner,p_session_id,p_local_date,p_duration_minutes,p_task_id,
      p_task_title,p_completed_at,p_local_offset_minutes)
    returning * into v_session;
    select coalesce(pg_catalog.sum(a.amount),0) into v_used
      from public.xp_awards a
      join public.focus_sessions s
        on s.owner=a.owner and s.session_id=a.source_id
      where a.owner=v_owner and a.source='focus_done'
        and s.local_date=p_local_date and s.session_id<>p_session_id;
    -- A capped session still gets its award row, with an amount of 0.
    insert into public.xp_awards(owner,source,source_id,amount,awarded_at)
    values(v_owner,'focus_done',p_session_id,
      least(public.focus_session_xp_v1(p_duration_minutes),
        greatest(0,120 - v_used)),
      p_completed_at)
    on conflict(owner,source,source_id) do nothing;
  end if;

  select * into v_award from public.xp_awards a
    where a.owner=v_owner and a.source='focus_done'
      and a.source_id=p_session_id;
  v_outcome := pg_catalog.jsonb_build_object(
    'operation_id',p_operation_id,
    'session_id',p_session_id,
    'session',pg_catalog.to_jsonb(v_session) - 'owner' - 'received_at',
    'canonical_award',pg_catalog.jsonb_build_object(
      'source',v_award.source,'source_id',v_award.source_id,
      'amount',v_award.amount,'awarded_at',v_award.awarded_at),
    'replayed',false);
  insert into public.focus_operation_receipts(owner,operation_id,session_id,
    request_fingerprint,outcome)
  values(v_owner,p_operation_id,p_session_id,v_request_fingerprint,v_outcome);
  return v_outcome;
end;
$$;

-- ---------------------------------------------------------------------------
-- Function grants: authenticated execution only
-- ---------------------------------------------------------------------------

revoke all on function public.focus_session_xp_v1(integer) from public,anon;
revoke all on function public.apply_focus_session_v1(
  uuid,date,integer,uuid,text,timestamptz,integer,text) from public,anon;
grant execute on function public.focus_session_xp_v1(integer) to authenticated;
grant execute on function public.apply_focus_session_v1(
  uuid,date,integer,uuid,text,timestamptz,integer,text) to authenticated;

notify pgrst,'reload schema';
commit;
