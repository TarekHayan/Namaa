-- T016: Focus sessions are immutable per
-- specs/010-focus-pomodoro/contracts/focus-sync.md: the same session ID with
-- identical content converges, different content is rejected, and there is
-- never a conflict row.
begin;
select plan(14);
insert into auth.users(instance_id,id,aud,role,email,encrypted_password,created_at,updated_at)
values('00000000-0000-0000-0000-000000000000',
  '30000000-0000-4000-8000-00000000000a','authenticated','authenticated',
  'focus-conflict@example.com','x',now(),now());

create function pg_temp.submit(p_session uuid,p_op text,
  p_minutes integer default 25,p_title text default 'Write report',
  p_date date default '2026-11-24',
  p_completed timestamptz default '2026-11-24 10:25:00+00',
  p_offset integer default 120,
  p_task uuid default 'd0000000-0000-4000-8000-000000000001')
returns jsonb language plpgsql as $$
begin
  return public.apply_focus_session_v1(p_session,p_date,p_minutes,p_task,
    p_title,p_completed,p_offset,p_op);
exception when others then
  return jsonb_build_object('error',sqlstate || ' ' || sqlerrm);
end $$;

set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-00000000000a","role":"authenticated"}',true);

select is(pg_temp.submit('c0000000-0000-4000-8000-000000000001','op-1')
  ->'canonical_award'->>'amount','15','the first call records the session');

-- Identical content under a new operation ID converges.
select is(pg_temp.submit('c0000000-0000-4000-8000-000000000001','op-2')
  - 'session',
  '{"operation_id":"op-2","replayed":false,
    "session_id":"c0000000-0000-4000-8000-000000000001",
    "canonical_award":{"source":"focus_done","amount":15,
      "source_id":"c0000000-0000-4000-8000-000000000001",
      "awarded_at":"2026-11-24T10:25:00+00:00"}}'::jsonb,
  'a new operation with identical content returns the stored award');
select is(pg_temp.submit('c0000000-0000-4000-8000-000000000001','op-2')
  ->>'replayed','true','that second operation has its own receipt');

-- Different content under a new operation ID is rejected.
select is(pg_temp.submit('c0000000-0000-4000-8000-000000000001','op-length',
  p_minutes=>50)->>'error',
  '22023 Focus session identity reused with different content',
  'another length is rejected');
select is(pg_temp.submit('c0000000-0000-4000-8000-000000000001','op-title',
  p_title=>'Another title')->>'error',
  '22023 Focus session identity reused with different content',
  'another title is rejected');
select is(pg_temp.submit('c0000000-0000-4000-8000-000000000001','op-task',
  p_task=>'d0000000-0000-4000-8000-000000000002')->>'error',
  '22023 Focus session identity reused with different content',
  'another task is rejected');
select is(pg_temp.submit('c0000000-0000-4000-8000-000000000001','op-no-task',
  p_task=>null,p_title=>null)->>'error',
  '22023 Focus session identity reused with different content',
  'dropping the task is rejected');
select is(pg_temp.submit('c0000000-0000-4000-8000-000000000001','op-date',
  p_date=>'2026-11-25',p_completed=>'2026-11-25 10:25:00+00')->>'error',
  '22023 Focus session identity reused with different content',
  'another date is rejected');
select is(pg_temp.submit('c0000000-0000-4000-8000-000000000001','op-offset',
  p_offset=>60)->>'error',
  '22023 Focus session identity reused with different content',
  'another offset is rejected');

reset role;
select results_eq(
  $$select duration_minutes,task_id::text,task_title,local_date,
      completed_at,local_offset_minutes
    from public.focus_sessions
    where owner='30000000-0000-4000-8000-00000000000a'$$,
  $$values(25,'d0000000-0000-4000-8000-000000000001','Write report',
    '2026-11-24'::date,'2026-11-24 10:25:00+00'::timestamptz,120)$$,
  'the stored session is unchanged');
select results_eq(
  $$select source_id::text,amount from public.xp_awards
    where owner='30000000-0000-4000-8000-00000000000a'$$,
  $$values ('c0000000-0000-4000-8000-000000000001',15)$$,
  'the stored award is unchanged and there is only one');
select is((select count(*) from public.focus_operation_receipts
  where owner='30000000-0000-4000-8000-00000000000a'),2::bigint,
  'the rejected operations leave no receipt');

-- A second device's session on the same day is a separate session.
set local role authenticated;
select pg_temp.submit('c0000000-0000-4000-8000-000000000002','op-device-b');
select is((select count(*) from public.focus_sessions
  where local_date='2026-11-24'),2::bigint,
  'two devices'' sessions on one day both exist, with no duplicate');
reset role;
select is((select count(*) from information_schema.tables
  where table_schema='public' and table_name like 'focus%conflict%'),
  0::bigint,'Focus has no conflict table');

select * from finish();
rollback;
