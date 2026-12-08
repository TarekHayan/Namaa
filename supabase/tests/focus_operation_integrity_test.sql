-- T015: Focus operation integrity per
-- specs/010-focus-pomodoro/contracts/focus-sync.md: validation without side
-- effects, replays, reused operation IDs and a lost acknowledgement.
begin;
select plan(37);
insert into auth.users(instance_id,id,aud,role,email,encrypted_password,created_at,updated_at)
values('00000000-0000-0000-0000-000000000000',
  '20000000-0000-4000-8000-00000000000a','authenticated','authenticated',
  'focus-op@example.com','x',now(),now());

-- Every argument defaults to a valid value, so each case names only what it
-- changes. Errors come back as '<sqlstate> <message>'.
create function pg_temp.submit(
  p_session uuid default 'b0000000-0000-4000-8000-000000000001',
  p_date date default '2026-11-24',p_minutes integer default 25,
  p_task uuid default null,p_title text default null,
  p_completed timestamptz default '2026-11-24 10:25:00+00',
  p_offset integer default 120,p_op text default 'op-1')
returns jsonb language plpgsql as $$
begin
  return public.apply_focus_session_v1(p_session,p_date,p_minutes,p_task,
    p_title,p_completed,p_offset,p_op);
exception when others then
  return jsonb_build_object('error',sqlstate || ' ' || sqlerrm);
end $$;

set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"20000000-0000-4000-8000-00000000000a","role":"authenticated"}',true);

-- Malformed input.
select is(pg_temp.submit(p_session=>null)->>'error',
  '22023 Invalid Focus session operation','a missing session ID is rejected');
select is(pg_temp.submit(p_date=>null)->>'error',
  '22023 Invalid Focus session operation','a missing date is rejected');
select is(pg_temp.submit(p_minutes=>null)->>'error',
  '22023 Invalid Focus session operation','a missing duration is rejected');
select is(pg_temp.submit(p_minutes=>0)->>'error',
  '22023 Invalid Focus session operation','0 minutes is rejected');
select is(pg_temp.submit(p_minutes=>181)->>'error',
  '22023 Invalid Focus session operation','181 minutes is rejected');
select is(pg_temp.submit(p_task=>'d0000000-0000-4000-8000-000000000001')
  ->>'error','22023 Invalid Focus session operation',
  'a task ID without a title is rejected');
select is(pg_temp.submit(p_title=>'Title')->>'error',
  '22023 Invalid Focus session operation',
  'a title without a task ID is rejected');
select is(pg_temp.submit(p_task=>'d0000000-0000-4000-8000-000000000001',
  p_title=>'   ')->>'error','22023 Invalid Focus session operation',
  'a blank title is rejected');
select is(pg_temp.submit(p_task=>'d0000000-0000-4000-8000-000000000001',
  p_title=>repeat('x',2001))->>'error',
  '22023 Invalid Focus session operation','a 2001-character title is rejected');
select is(pg_temp.submit(p_completed=>null)->>'error',
  '22023 Invalid Focus session operation',
  'a missing completion time is rejected');
select is(pg_temp.submit(p_offset=>null)->>'error',
  '22023 Invalid Focus session operation','a missing offset is rejected');
select is(pg_temp.submit(p_offset=>1081,p_date=>'2026-11-25')->>'error',
  '22023 Invalid Focus session operation','an offset above 1080 is rejected');
select is(pg_temp.submit(p_offset=>-1081,p_date=>'2026-11-23')->>'error',
  '22023 Invalid Focus session operation','an offset below -1080 is rejected');
select is(pg_temp.submit(p_op=>null)->>'error',
  '22023 Invalid Focus session operation','a missing operation ID is rejected');
select is(pg_temp.submit(p_op=>'  ')->>'error',
  '22023 Invalid Focus session operation','a blank operation ID is rejected');
select is(pg_temp.submit(p_op=>repeat('x',129))->>'error',
  '22023 Invalid Focus session operation',
  'an operation ID over 128 characters is rejected');

-- Date rules. The far date matches its own completion time, so only the
-- two-day limit can reject it.
select is(pg_temp.submit(
  p_date=>(now() at time zone 'UTC')::date + 3,
  p_completed=>((now() at time zone 'UTC')::date + 3 + time '12:00')
    at time zone 'UTC',p_offset=>0)->>'error',
  '22023 Focus session outside its day',
  'a date more than 2 days ahead is rejected');
select is(pg_temp.submit(p_date=>'2026-11-25')->>'error',
  '22023 Focus session outside its day',
  'a date that does not match the completion time is rejected');
select is(pg_temp.submit(p_completed=>'2026-11-24 22:30:00+00')->>'error',
  '22023 Focus session outside its day',
  'the date is checked at the offset, not in UTC');
select is(pg_temp.submit(p_completed=>'infinity')->>'error',
  '22023 Focus session outside its day',
  'an infinite completion time is rejected');

reset role;
select is((select count(*) from public.focus_sessions
  where owner='20000000-0000-4000-8000-00000000000a'),0::bigint,
  'rejected calls write no session');
select is((select count(*) from public.xp_awards
  where owner='20000000-0000-4000-8000-00000000000a'),0::bigint,
  'rejected calls write no award');
select is((select count(*) from public.focus_operation_receipts
  where owner='20000000-0000-4000-8000-00000000000a'),0::bigint,
  'rejected calls write no receipt');
set local role authenticated;

-- The response shape.
select is(pg_temp.submit(p_task=>'d0000000-0000-4000-8000-000000000001',
    p_title=>'Write report') - 'session' - 'canonical_award',
  '{"operation_id":"op-1","replayed":false,
    "session_id":"b0000000-0000-4000-8000-000000000001"}'::jsonb,
  'the first call is not a replay and names its operation and session');
select is((select jsonb_agg(key order by key) from jsonb_object_keys(
    pg_temp.submit(p_task=>'d0000000-0000-4000-8000-000000000001',
      p_title=>'Write report')->'session') as key),
  '["completed_at","duration_minutes","local_date","local_offset_minutes",
    "session_id","task_id","task_title"]'::jsonb,
  'the session holds exactly the contract fields');

-- An exact replay, which is also what a lost acknowledgement sends.
select is(pg_temp.submit(p_task=>'d0000000-0000-4000-8000-000000000001',
    p_title=>'Write report')->>'replayed','true',
  'an exact replay is marked as replayed');
select is((pg_temp.submit(p_task=>'d0000000-0000-4000-8000-000000000001',
    p_title=>'Write report')->'canonical_award') - 'awarded_at',
  '{"source":"focus_done","amount":15,
    "source_id":"b0000000-0000-4000-8000-000000000001"}'::jsonb,
  'a replay returns the stored award');
select is((select awarded_at from public.xp_awards where source='focus_done'),
  '2026-11-24 10:25:00+00'::timestamptz,
  'the award is dated at the completion time');

-- The same operation ID with any different content is rejected.
select is(pg_temp.submit(p_minutes=>50,
    p_task=>'d0000000-0000-4000-8000-000000000001',
    p_title=>'Write report')->>'error',
  '22023 Focus operation ID reused with different content',
  'a reused operation ID with another length is rejected');
select is(pg_temp.submit(p_task=>'d0000000-0000-4000-8000-000000000001',
    p_title=>'Another title')->>'error',
  '22023 Focus operation ID reused with different content',
  'a reused operation ID with another title is rejected');
select is(pg_temp.submit(p_session=>'b0000000-0000-4000-8000-000000000002',
    p_task=>'d0000000-0000-4000-8000-000000000001',
    p_title=>'Write report')->>'error',
  '22023 Focus operation ID reused with different content',
  'a reused operation ID for another session is rejected');
select is(pg_temp.submit(p_completed=>'2026-11-24 10:25:00.000001+00',
    p_task=>'d0000000-0000-4000-8000-000000000001',
    p_title=>'Write report')->>'error',
  '22023 Focus operation ID reused with different content',
  'a completion time one microsecond later counts as different content');

reset role;
select results_eq(
  $$select session_id::text,duration_minutes,task_title
    from public.focus_sessions
    where owner='20000000-0000-4000-8000-00000000000a'$$,
  $$values('b0000000-0000-4000-8000-000000000001',25,'Write report')$$,
  'replays and rejected reuse leave one unchanged session');
select is((select count(*) from public.xp_awards
  where owner='20000000-0000-4000-8000-00000000000a'),1::bigint,
  'and one award');
select is((select count(*) from public.focus_operation_receipts
  where owner='20000000-0000-4000-8000-00000000000a'),1::bigint,
  'and one receipt');

-- Limits that must be accepted.
set local role authenticated;
select is(pg_temp.submit(p_session=>'b0000000-0000-4000-8000-000000000003',
    p_task=>'d0000000-0000-4000-8000-000000000001',
    p_title=>repeat('𝐀',2000),p_op=>repeat('x',128))->>'error',null,
  'a 2000-code-point title and a 128-character operation ID are accepted');
select is(pg_temp.submit(p_session=>'b0000000-0000-4000-8000-000000000004',
    p_date=>'2026-11-25',p_offset=>1080,p_op=>'op-offset')->>'error',null,
  'an offset of 1080 is accepted');

reset role;
select * from finish();
rollback;
