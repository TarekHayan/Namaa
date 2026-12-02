-- T015: Focus access control per specs/010-focus-pomodoro/contracts/focus-sync.md:
-- no anonymous access, no cross-account read or write, and no direct client
-- write to the sessions or the receipts.
begin;
select plan(23);
insert into auth.users(instance_id,id,aud,role,email,encrypted_password,created_at,updated_at)
values('00000000-0000-0000-0000-000000000000',
  '10000000-0000-4000-8000-00000000000a','authenticated','authenticated',
  'focus-iso-a@example.com','x',now(),now()),
  ('00000000-0000-0000-0000-000000000000',
  '10000000-0000-4000-8000-00000000000b','authenticated','authenticated',
  'focus-iso-b@example.com','x',now(),now());

create function pg_temp.submit(p_session uuid,p_minutes integer,p_op text)
returns jsonb language sql as $$
  select public.apply_focus_session_v1(p_session,'2026-11-24',p_minutes,
    null,null,'2026-11-24 10:25:00+00',120,p_op);
$$;

-- Privileges.
select ok(not has_function_privilege('anon',
  'public.apply_focus_session_v1(uuid,date,integer,uuid,text,timestamptz,integer,text)',
  'execute'),'anon cannot execute the RPC');
select ok(has_function_privilege('authenticated',
  'public.apply_focus_session_v1(uuid,date,integer,uuid,text,timestamptz,integer,text)',
  'execute'),'authenticated can execute the RPC');
select ok(not has_function_privilege('anon',
  'public.focus_session_xp_v1(integer)','execute'),
  'anon cannot execute the XP function');
select ok(not has_table_privilege('anon','public.focus_sessions',
  'select,insert,update,delete'),'anon has no privilege on the sessions');
select ok(not has_table_privilege('anon','public.focus_operation_receipts',
  'select,insert,update,delete'),'anon has no privilege on the receipts');
select ok(has_table_privilege('authenticated','public.focus_sessions','select'),
  'authenticated can read sessions (through RLS)');
select ok(not has_table_privilege('authenticated','public.focus_sessions',
  'insert,update,delete,truncate'),
  'authenticated cannot write sessions directly');
select ok(not has_table_privilege('authenticated',
  'public.focus_operation_receipts','select,insert,update,delete'),
  'authenticated has no privilege on the receipts');
select is((select count(*) from pg_catalog.pg_class c
  where c.oid in ('public.focus_sessions'::regclass,
    'public.focus_operation_receipts'::regclass) and c.relrowsecurity),
  2::bigint,'RLS is on for both tables');

-- Anonymous callers.
set local role anon;
select throws_ok(
  $$select pg_temp.submit('a0000000-0000-4000-8000-000000000001',25,'anon')$$,
  '42501',null,'an anonymous call is refused');
select throws_ok('select * from public.focus_sessions','42501',null,
  'an anonymous read of the sessions is refused');
select throws_ok('select * from public.focus_operation_receipts','42501',null,
  'an anonymous read of the receipts is refused');

-- A signed-in role without a user is refused by the function itself.
set local role authenticated;
select set_config('request.jwt.claims','{"role":"authenticated"}',true);
select throws_ok(
  $$select pg_temp.submit('a0000000-0000-4000-8000-000000000001',25,'no-user')$$,
  '42501','Not authenticated','a call without a user is refused');

-- Owner A records a session.
select set_config('request.jwt.claims',
  '{"sub":"10000000-0000-4000-8000-00000000000a","role":"authenticated"}',true);
select is(pg_temp.submit('a0000000-0000-4000-8000-000000000001',25,'op-a')
  ->'canonical_award'->>'amount','15','owner A records a session');

-- Owner B sees nothing of it.
select set_config('request.jwt.claims',
  '{"sub":"10000000-0000-4000-8000-00000000000b","role":"authenticated"}',true);
select is((select count(*) from public.focus_sessions),0::bigint,
  'owner B cannot read A''s sessions');
select is((select count(*) from public.xp_awards where source='focus_done'),
  0::bigint,'owner B cannot read A''s Focus awards');
select throws_ok('select * from public.focus_operation_receipts','42501',null,
  'owner B cannot read any receipt');

-- The owner always comes from the caller: B reusing A's session ID and
-- operation ID writes B's own session and leaves A's alone.
select is(pg_temp.submit('a0000000-0000-4000-8000-000000000001',50,'op-a')
  ->'canonical_award'->>'amount','30',
  'the same IDs under owner B are B''s own session');
reset role;
select results_eq(
  $$select owner::text,duration_minutes from public.focus_sessions
    where session_id='a0000000-0000-4000-8000-000000000001' order by owner$$,
  $$values('10000000-0000-4000-8000-00000000000a',25),
    ('10000000-0000-4000-8000-00000000000b',50)$$,
  'A''s session is unchanged and B has its own');

-- No direct client write, even to the caller's own rows.
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"10000000-0000-4000-8000-00000000000a","role":"authenticated"}',true);
select throws_ok(
  $$insert into public.focus_sessions(owner,session_id,local_date,
      duration_minutes,completed_at,local_offset_minutes)
    values(auth.uid(),'a0000000-0000-4000-8000-000000000002','2026-11-24',25,
      '2026-11-24 10:25:00+00',120)$$,
  '42501',null,'a direct insert is refused');
select throws_ok('update public.focus_sessions set duration_minutes=180',
  '42501',null,'a direct update is refused');
select throws_ok('delete from public.focus_sessions',
  '42501',null,'a direct delete is refused');
select throws_ok(
  $$insert into public.xp_awards(owner,source,source_id,amount,awarded_at)
    values(auth.uid(),'focus_done','a0000000-0000-4000-8000-000000000003',
      108,now())$$,
  '42501',null,'a direct Focus award is refused');

reset role;
select * from finish();
rollback;
