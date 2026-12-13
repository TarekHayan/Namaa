begin;
select plan(20);

insert into auth.users(instance_id,id,aud,role,email,encrypted_password,created_at,updated_at)
values
('00000000-0000-0000-0000-000000000000','81111111-1111-4111-8111-111111111111','authenticated','authenticated','project-a@example.com','x',now(),now()),
('00000000-0000-0000-0000-000000000000','82222222-2222-4222-8222-222222222222','authenticated','authenticated','project-b@example.com','x',now(),now());

insert into public.projects(owner,id,payload,updated_at) values
('81111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','{}',now());
insert into public.project_items(owner,id,project_id,payload,updated_at) values
('81111111-1111-4111-8111-111111111111','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','{}',now());
insert into public.project_operation_receipts(owner,operation_id,entity_type,entity_id,kind,request_payload,request_updated_at,result_payload,result_updated_at) values
('81111111-1111-4111-8111-111111111111','project-isolation','project','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','create','{}',now(),'{}',now());

set local role authenticated;
select set_config('request.jwt.claims','{"sub":"81111111-1111-4111-8111-111111111111","role":"authenticated"}',true);
select is((select count(*) from public.projects),1::bigint,'owner reads project');
select is((select count(*) from public.project_items),1::bigint,'owner reads project item');
select throws_ok($$select count(*) from public.project_operation_receipts$$,'42501',null,'owner cannot read receipts');
select set_config('request.jwt.claims','{"sub":"82222222-2222-4222-8222-222222222222","role":"authenticated"}',true);
select is((select count(*) from public.projects),0::bigint,'foreign project hidden');
select is((select count(*) from public.project_items),0::bigint,'foreign project item hidden');
select throws_ok($$select count(*) from public.project_operation_receipts$$,'42501',null,'foreign receipt not readable');
-- A foreign account cannot overwrite or tombstone the first account's rows.
select is((select replayed from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  jsonb_build_object('ownerId','82222222-2222-4222-8222-222222222222','id','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','name','Mine','updatedAt','2026-12-01T09:00:00Z','deletedAt',null),
  'foreign-create','2026-12-01T09:00:00Z','create',null)),false,'foreign account gets its own row under the same id');
select is((select count(*) from public.projects),1::bigint,'foreign account sees only its own row');
select throws_ok($$select public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  jsonb_build_object('ownerId','81111111-1111-4111-8111-111111111111','id','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','name','Steal','updatedAt','2026-12-01T10:00:00Z','deletedAt',null),
  'foreign-steal','2026-12-01T10:00:00Z','update',null)$$,'22023',null,'payload owner must be the caller');
reset role;
select is((select payload from public.projects where owner='81111111-1111-4111-8111-111111111111'),'{}'::jsonb,'first account row untouched');
select ok(not has_table_privilege('authenticated','public.projects','INSERT'),'direct project insert denied');
select ok(not has_table_privilege('authenticated','public.projects','UPDATE'),'direct project update denied');
select ok(not has_table_privilege('authenticated','public.project_items','INSERT'),'direct item insert denied');
select ok(not has_table_privilege('authenticated','public.project_items','DELETE'),'direct item delete denied');
select ok(not has_table_privilege('authenticated','public.project_operation_receipts','SELECT'),'receipt read denied');
select ok(not has_table_privilege('anon','public.projects','SELECT'),'anonymous project read denied');
select ok(not has_table_privilege('anon','public.project_items','SELECT'),'anonymous item read denied');
select ok(not has_table_privilege('anon','public.project_operation_receipts','SELECT'),'anonymous receipt read denied');
select ok(not has_function_privilege('anon','public.apply_project_change_v1(text,uuid,jsonb,text,timestamptz,text,timestamptz)','EXECUTE'),'anonymous RPC denied');
select ok(has_function_privilege('authenticated','public.apply_project_change_v1(text,uuid,jsonb,text,timestamptz,text,timestamptz)','EXECUTE'),'authenticated RPC allowed');
select * from finish();
rollback;
