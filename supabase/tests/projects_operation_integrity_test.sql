begin;
select plan(21);
insert into auth.users(instance_id,id,aud,role,email,encrypted_password,created_at,updated_at)
values ('00000000-0000-0000-0000-000000000000','83333333-3333-4333-8333-333333333333','authenticated','authenticated','project-ops@example.com','x',now(),now());
create schema if not exists tests;
create function tests.project_payload(p_name text,p_at timestamptz,p_deleted boolean default false)
returns jsonb language sql as $$
  select jsonb_build_object('ownerId','83333333-3333-4333-8333-333333333333',
    'id','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','name',p_name,
    'createdAt','2026-12-01T08:00:00Z','updatedAt',p_at::text,
    'deletedAt',case when p_deleted then p_at::text else null end);
$$;
create function tests.item_payload(p_id uuid,p_kind text,p_title text,p_at timestamptz,
  p_project uuid default 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',p_deleted boolean default false)
returns jsonb language sql as $$
  select jsonb_build_object('ownerId','83333333-3333-4333-8333-333333333333',
    'id',p_id::text,'projectId',p_project::text,'kind',p_kind,'title',p_title,
    'parentBranchId',null,'sortKey',1.5,
    'createdAt','2026-12-01T08:00:00Z','updatedAt',p_at::text,
    'deletedAt',case when p_deleted then p_at::text else null end);
$$;
grant usage on schema tests to authenticated;
grant execute on function tests.project_payload(text,timestamptz,boolean),
  tests.item_payload(uuid,text,text,timestamptz,uuid,boolean) to authenticated;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"83333333-3333-4333-8333-333333333333","role":"authenticated"}',true);

select is((select replayed from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('P','2026-12-01T09:00:00Z'),
  'p-create','2026-12-01T09:00:00Z','create',null)),false,'first project operation commits');
select is((select replayed from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('P','2026-12-01T09:00:00Z'),
  'p-create','2026-12-01T09:00:00Z','create',null)),true,'same operation replays the stored receipt');
select is((select payload->>'name' from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('P','2026-12-01T09:00:00Z'),
  'p-create','2026-12-01T09:00:00Z','create',null)),'P','replay returns the stored result');
select throws_ok($$select public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('Other','2026-12-01T09:00:00Z'),
  'p-create','2026-12-01T09:00:00Z','create',null)$$,'22023',null,'same operation with other content is rejected');
select throws_ok($$select public.apply_project_change_v1('project_item',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.item_payload('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','note','N','2026-12-01T09:00:00Z'),
  'p-create','2026-12-01T09:00:00Z','create',null)$$,'22023',null,'same operation with another entity type is rejected');
select is((select count(*) from public.projects),1::bigint,'one project row');

-- Item before its project is fine; items are stored by project id.
select is((select replayed from public.apply_project_change_v1('project_item',
  'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
  tests.item_payload('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','branch','B','2026-12-01T09:01:00Z','cccccccc-cccc-4ccc-8ccc-cccccccccccc'),
  'i-orphan','2026-12-01T09:01:00Z','create',null)),false,'item without its project is accepted');
select is((select project_id from public.project_items where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),'cccccccc-cccc-4ccc-8ccc-cccccccccccc'::uuid,'project id column follows the payload');
select is((select replayed from public.apply_project_change_v1('project_item',
  'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
  tests.item_payload('dddddddd-dddd-4ddd-8ddd-dddddddddddd','note','N','2026-12-01T09:02:00Z'),
  'i-note','2026-12-01T09:02:00Z','create',null)),false,'note commits');

-- Argument and payload validation.
select throws_ok($$select public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('P','2026-12-01T09:00:00Z'),
  'bad-time','2026-12-01T09:05:00Z','update',null)$$,'22023',null,'payload time must match the argument');
select throws_ok($$select public.apply_project_change_v1('project',
  'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee',tests.project_payload('P','2026-12-01T09:00:00Z'),
  'bad-id','2026-12-01T09:00:00Z','update',null)$$,'22023',null,'payload id must match the argument');
select throws_ok($$select public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('   ','2026-12-01T09:10:00Z'),
  'bad-name','2026-12-01T09:10:00Z','update',null)$$,'22023',null,'blank name rejected');
select throws_ok($$select public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('P','2026-12-01T09:10:00Z',true),
  'bad-delete','2026-12-01T09:10:00Z','update',null)$$,'22023',null,'update with a deletedAt rejected');
select throws_ok($$select public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('P','2026-12-01T09:10:00Z'),
  'bad-kind','2026-12-01T09:10:00Z','archive',null)$$,'22023',null,'unknown kind rejected');
select throws_ok($$select public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('P','2026-12-01T09:10:00Z'),
  '  ','2026-12-01T09:10:00Z','update',null)$$,'22023',null,'blank operation id rejected');
select throws_ok($$select public.apply_project_change_v1('task',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_payload('P','2026-12-01T09:10:00Z'),
  'bad-type','2026-12-01T09:10:00Z','update',null)$$,'22023',null,'unknown entity type rejected');
select throws_ok($$select public.apply_project_change_v1('project_item',
  'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
  tests.item_payload('dddddddd-dddd-4ddd-8ddd-dddddddddddd','task','N','2026-12-01T09:10:00Z'),
  'bad-item-kind','2026-12-01T09:10:00Z','update',null)$$,'22023',null,'item kind must be branch or note');
select throws_ok($$select public.apply_project_change_v1('project_item',
  'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
  tests.item_payload('dddddddd-dddd-4ddd-8ddd-dddddddddddd','note','N','2026-12-01T09:10:00Z','ffffffff-ffff-4fff-8fff-ffffffffffff'),
  'move-project','2026-12-01T09:10:00Z','update','2026-12-01T09:02:00Z')$$,'22023',null,'an item cannot move to another project');
select throws_ok($$select public.apply_project_change_v1('project_item',
  'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
  tests.item_payload('dddddddd-dddd-4ddd-8ddd-dddddddddddd','branch','N','2026-12-01T09:11:00Z'),
  'change-kind','2026-12-01T09:11:00Z','update','2026-12-01T09:02:00Z')$$,'22023',null,'an item kind cannot change');
select throws_ok($$select public.apply_project_change_v1('project_item',
  'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
  tests.item_payload('dddddddd-dddd-4ddd-8ddd-dddddddddddd','note','N','2026-12-01T09:12:00Z') - 'sortKey',
  'no-sort-key','2026-12-01T09:12:00Z','update','2026-12-01T09:02:00Z')$$,'22023',null,'an item without a sort key is rejected');
reset role;
select is((select count(*) from public.project_operation_receipts),3::bigint,'only committed operations leave a receipt');
select * from finish();
rollback;
