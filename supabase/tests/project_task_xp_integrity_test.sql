-- A task placed in a project, with no date, earns the 20 XP once, also after
-- delete, restore and reopen; the task RPC is unchanged (011, FR-020).
begin;
select plan(11);
insert into auth.users(instance_id,id,aud,role,email,encrypted_password,created_at,updated_at)
values ('00000000-0000-0000-0000-000000000000','85555555-5555-4555-8555-555555555555','authenticated','authenticated','project-xp@example.com','x',now(),now());
create schema if not exists tests;
create function tests.placed_task(p_done timestamptz,p_at timestamptz)
returns jsonb language sql as $$
  select jsonb_build_object('title','Placed','completedAt',p_done::text,
    'completionXp',99,'projectId','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    'branchId','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','sortKey',2.5,
    'checklistItems','[]'::jsonb,'updatedAt',p_at::text);
$$;
grant usage on schema tests to authenticated;
grant execute on function tests.placed_task(timestamptz,timestamptz) to authenticated;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"85555555-5555-4555-8555-555555555555","role":"authenticated"}',true);

select lives_ok($$select public.apply_task_change_v2('cccccccc-cccc-4ccc-8ccc-cccccccccccc',
  tests.placed_task(null,'2026-12-01T09:00:00Z'),'x-create','2026-12-01T09:00:00Z','create',null)$$,
  'an undated placed task is stored');
select is((select payload->>'projectId' from public.tasks),'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','placement is kept in the payload');
select is((select count(*) from public.xp_awards),0::bigint,'creating it awards nothing');
select lives_ok($$select public.apply_task_change_v2('cccccccc-cccc-4ccc-8ccc-cccccccccccc',
  tests.placed_task('2026-12-01T10:00:00Z','2026-12-01T10:00:00Z'),'x-done','2026-12-01T10:00:00Z','update','2026-12-01T09:00:00Z')$$,
  'finishing it succeeds');
select is((select amount from public.xp_awards where source='task_done'),20,'finishing awards 20, not the client amount');
select lives_ok($$select public.apply_task_change_v2('cccccccc-cccc-4ccc-8ccc-cccccccccccc',
  jsonb_set(tests.placed_task('2026-12-01T10:00:00Z','2026-12-01T11:00:00Z'),'{deletedAt}','"2026-12-01T11:00:00Z"'),
  'x-delete','2026-12-01T11:00:00Z','delete','2026-12-01T10:00:00Z')$$,
  'deleting it succeeds');
select lives_ok($$select public.apply_task_change_v2('cccccccc-cccc-4ccc-8ccc-cccccccccccc',
  tests.placed_task('2026-12-01T10:00:00Z','2026-12-01T12:00:00Z'),'x-restore','2026-12-01T12:00:00Z','update','2026-12-01T11:00:00Z')$$,
  'restoring it succeeds');
select lives_ok($$select public.apply_task_change_v2('cccccccc-cccc-4ccc-8ccc-cccccccccccc',
  tests.placed_task(null,'2026-12-01T13:00:00Z'),'x-reopen','2026-12-01T13:00:00Z','update','2026-12-01T12:00:00Z')$$,
  'reopening it succeeds');
select lives_ok($$select public.apply_task_change_v2('cccccccc-cccc-4ccc-8ccc-cccccccccccc',
  tests.placed_task('2026-12-01T14:00:00Z','2026-12-01T14:00:00Z'),'x-done-again','2026-12-01T14:00:00Z','update','2026-12-01T13:00:00Z')$$,
  'finishing it again succeeds');
select is((select count(*) from public.xp_awards where source='task_done'),1::bigint,'still one award for the task');
select is((select amount from public.xp_awards where source='task_done'),20,'the award is still 20');
select * from finish();
rollback;
