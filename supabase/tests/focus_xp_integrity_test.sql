-- T016: Focus XP per specs/010-focus-pomodoro/contracts/focus-sync.md: the
-- amounts, the 120 XP cap per local date (also under concurrency), and awards
-- that are never changed or repeated.
begin;
select plan(27);
insert into auth.users(instance_id,id,aud,role,email,encrypted_password,created_at,updated_at)
values('00000000-0000-0000-0000-000000000000',
  '40000000-0000-4000-8000-00000000000a','authenticated','authenticated',
  'focus-xp@example.com','x',now(),now());

-- Other domains' awards, all on the day the cap is tested.
insert into public.xp_awards(owner,source,source_id,amount,awarded_at)
select '40000000-0000-4000-8000-00000000000a',source,gen_random_uuid(),amount,
  '2026-11-24 05:00:00+00'
from (values('task_done',20),('prayer_done',10),('prayer_done',5),
  ('adhkar_set_done',15),('qiyam_done',30)) as v(source,amount);
create temporary table other_awards as
  select * from public.xp_awards
  where owner='40000000-0000-4000-8000-00000000000a';

-- Session N of a day completes N minutes after 08:00 UTC.
create function pg_temp.session_id(p_day date,p_n integer)
returns uuid language sql immutable as $$
  select ('e0000000-0000-4000-8000-' || to_char(p_day,'YYYYMMDD')
    || lpad(p_n::text,4,'0'))::uuid;
$$;
create function pg_temp.submit(p_day date,p_n integer,p_minutes integer)
returns integer language sql as $$
  select (public.apply_focus_session_v1(pg_temp.session_id(p_day,p_n),p_day,
    p_minutes,null,null,
    (p_day + time '08:00') at time zone 'UTC' + p_n * interval '1 minute',
    0,'op-' || p_day || '-' || p_n)->'canonical_award'->>'amount')::integer;
$$;

set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"40000000-0000-4000-8000-00000000000a","role":"authenticated"}',true);

-- The amounts in test/fixtures/focus/xp_vectors.json, shared with the Dart
-- tests. Keep both lists the same.
select is(public.focus_session_xp_v1(1),5,'1 minute earns 5 XP');
select is(public.focus_session_xp_v1(2),5,'2 minutes earn 5 XP');
select is(public.focus_session_xp_v1(25),15,'25 minutes earn 15 XP');
select is(public.focus_session_xp_v1(50),30,'50 minutes earn 30 XP');
select is(public.focus_session_xp_v1(51),31,'51 minutes earn 31 XP');
select is(public.focus_session_xp_v1(180),108,'180 minutes earn 108 XP');
select is(pg_temp.submit('2026-11-20',1,180),108,
  'a recorded 180-minute session earns its full 108 XP');

-- The cap. The other domains' 80 XP on this day do not count in it.
select results_eq(
  $$select pg_temp.submit('2026-11-24',n,25)
    from generate_series(1,8) as n order by n$$,
  $$select 15 from generate_series(1,8)$$,
  'eight 25-minute sessions earn 15 XP each, whatever other awards exist');
select is((select sum(a.amount) from public.xp_awards a
    join public.focus_sessions s on s.owner=a.owner
      and s.session_id=a.source_id
    where a.source='focus_done' and s.local_date='2026-11-24'),
  120::bigint,'together they earn 120');
select is(pg_temp.submit('2026-11-24',9,25),0,'the ninth earns 0');
select ok(exists(select 1 from public.focus_sessions
  where session_id=pg_temp.session_id('2026-11-24',9)),
  'the ninth session is still stored');
select ok(exists(select 1 from public.xp_awards where source='focus_done'
    and source_id=pg_temp.session_id('2026-11-24',9) and amount=0),
  'and has an award of 0');
select is(pg_temp.submit('2026-11-25',1,25),15,
  'the next day starts again from 0');

-- A partial award: 30 + 30 + 30 + 10 (from 17 minutes) is 100.
select results_eq(
  $$select pg_temp.submit('2026-11-26',n,m)
    from (values(1,50),(2,50),(3,50),(4,17)) as v(n,m) order by n$$,
  $$values (30),(30),(30),(10)$$,'four sessions earn 100 XP');
select is(pg_temp.submit('2026-11-26',5,50),20,
  'a 50-minute session after 100 XP earns only 20');

-- Replays change nothing.
create temporary table focus_awards as
  select * from public.xp_awards where source='focus_done';
select is(pg_temp.submit('2026-11-24',1,25),15,
  'replaying a session after the cap returns its first amount');
select is(pg_temp.submit('2026-11-24',9,25),0,
  'replaying a capped session still returns 0');
select is(pg_temp.submit('2026-11-26',5,50),20,
  'replaying a partial award returns the same amount');
select set_eq(
  $$select * from public.xp_awards where source='focus_done'$$,
  'select * from focus_awards','replays add and change no award');
select throws_ok('update public.xp_awards set amount=108','42501',null,
  'a client cannot change an award');
select throws_ok('delete from public.xp_awards','42501',null,
  'a client cannot delete an award');

reset role;
select set_eq(
  $$select * from public.xp_awards
    where owner='40000000-0000-4000-8000-00000000000a'
      and source<>'focus_done'$$,
  'select * from other_awards',
  'the Task, Prayer, Adhkar and Qiyam awards are unchanged');

-- ---------------------------------------------------------------------------
-- Concurrency. One transaction cannot race itself, so this part opens two
-- more connections to the local test database, with its default local
-- password. They commit, so their user (and, by cascade, all its rows) is
-- deleted before and after.
-- ---------------------------------------------------------------------------
create extension if not exists dblink with schema extensions;

create function pg_temp.connect(p_name text)
returns text language sql as $$
  select extensions.dblink_connect(p_name,format(
    'host=%s port=%s dbname=%s user=postgres password=postgres',
    host(inet_server_addr()),inet_server_port(),current_database()));
$$;
-- Starts a transaction as the test user.
create function pg_temp.begin_as_user(p_name text)
returns text language sql as $$
  select extensions.dblink_exec(p_name,$q$
    begin;
    set local role authenticated;
    set local request.jwt.claims =
      '{"sub":"40000000-0000-4000-8000-00000000000c","role":"authenticated"}';
  $q$);
$$;
create function pg_temp.apply_sql(p_n integer,p_minutes integer)
returns text language sql as $$
  select format($q$
    select public.apply_focus_session_v1(
      'f0000000-0000-4000-8000-%s','2026-11-24',%s,null,null,
      '2026-11-24 10:00:00+00',0,'race-%s')->'canonical_award'->>'amount'
  $q$,lpad(p_n::text,12,'0'),p_minutes,p_n);
$$;
-- Whether the connection starts waiting for an advisory lock within 10 s.
create function pg_temp.waits_for_lock(p_pid integer)
returns boolean language plpgsql as $$
begin
  for i in 1..100 loop
    if exists(select 1 from pg_catalog.pg_locks l where l.pid=p_pid
        and l.locktype='advisory' and not l.granted) then
      return true;
    end if;
    perform pg_sleep(0.1);
  end loop;
  return false;
end $$;

select pg_temp.connect('focus_a');
select pg_temp.connect('focus_b');
select extensions.dblink_exec('focus_a',$q$
  delete from auth.users where id='40000000-0000-4000-8000-00000000000c';
  insert into auth.users(instance_id,id,aud,role,email,encrypted_password,
    created_at,updated_at)
  values('00000000-0000-0000-0000-000000000000',
    '40000000-0000-4000-8000-00000000000c','authenticated','authenticated',
    'focus-race@example.com','x',now(),now());
$q$);
create temporary table race_b as
  select pid from extensions.dblink('focus_b','select pg_backend_pid()')
    as t(pid integer);

-- Seven 25-minute sessions leave 15 XP of the day's cap.
select pg_temp.begin_as_user('focus_a');
select amount from generate_series(1,7) as n,
  lateral extensions.dblink('focus_a',pg_temp.apply_sql(n,25))
    as t(amount text);
select extensions.dblink_exec('focus_a','commit');

-- A applies a 30 XP session and stays uncommitted while B applies another.
select pg_temp.begin_as_user('focus_a');
select is((select amount from extensions.dblink('focus_a',
    pg_temp.apply_sql(8,50)) as t(amount text)),'15',
  'the first concurrent session takes the 15 XP that are left');
select pg_temp.begin_as_user('focus_b');
select extensions.dblink_send_query('focus_b',pg_temp.apply_sql(9,50));
select ok(pg_temp.waits_for_lock((select pid from race_b)),
  'the second one waits for the day lock');
select extensions.dblink_exec('focus_a','commit');
select is((select amount from extensions.dblink_get_result('focus_b')
    as t(amount text)),'0','the second one then earns 0');
-- dblink needs one more, empty read before the connection can be reused.
select amount from extensions.dblink_get_result('focus_b') as t(amount text);
select extensions.dblink_exec('focus_b','commit');

select is((select sum(amount) from public.xp_awards
    where owner='40000000-0000-4000-8000-00000000000c'
      and source='focus_done'),
  120::bigint,'concurrent sessions never pass 120 XP together');
select is((select count(*) from public.focus_sessions
    where owner='40000000-0000-4000-8000-00000000000c'),
  9::bigint,'and both sessions are stored');

select extensions.dblink_exec('focus_a',
  $q$delete from auth.users
    where id='40000000-0000-4000-8000-00000000000c'$q$);
select extensions.dblink_disconnect('focus_a');
select extensions.dblink_disconnect('focus_b');

select * from finish();
rollback;
