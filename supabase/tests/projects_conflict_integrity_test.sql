begin;
select plan(19);
insert into auth.users(instance_id,id,aud,role,email,encrypted_password,created_at,updated_at)
values ('00000000-0000-0000-0000-000000000000','84444444-4444-4444-8444-444444444444','authenticated','authenticated','project-conflicts@example.com','x',now(),now());
create schema if not exists tests;
create function tests.project_version(p_name text,p_at timestamptz,p_deleted boolean default false)
returns jsonb language sql as $$
  select jsonb_build_object('ownerId','84444444-4444-4444-8444-444444444444',
    'id','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','name',p_name,
    'createdAt','2026-12-01T08:00:00Z','updatedAt',p_at::text,
    'deletedAt',case when p_deleted then p_at::text else null end);
$$;
create function tests.item_version(p_title text,p_at timestamptz,p_deleted boolean default false)
returns jsonb language sql as $$
  select jsonb_build_object('ownerId','84444444-4444-4444-8444-444444444444',
    'id','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    'projectId','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','kind','branch',
    'title',p_title,'parentBranchId',null,'sortKey',1,
    'createdAt','2026-12-01T08:00:00Z','updatedAt',p_at::text,
    'deletedAt',case when p_deleted then p_at::text else null end);
$$;
grant usage on schema tests to authenticated;
grant execute on function tests.project_version(text,timestamptz,boolean),
  tests.item_version(text,timestamptz,boolean) to authenticated;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"84444444-4444-4444-8444-444444444444","role":"authenticated"}',true);

select is((select conflict_detected from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('V1','2026-12-01T09:00:00Z'),
  'p1','2026-12-01T09:00:00Z','create',null)),false,'create is no conflict');
select is((select conflict_detected from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('V2','2026-12-01T09:05:00Z'),
  'p2','2026-12-01T09:05:00Z','update','2026-12-01T09:00:00Z')),false,'edit from the known base is no conflict');
-- Another device edits from the old base: newer wins, the older is retained.
select is((select conflict_detected from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('V3','2026-12-01T09:10:00Z'),
  'p3','2026-12-01T09:10:00Z','update','2026-12-01T09:00:00Z')),true,'newer edit from a stale base conflicts');
select is((select retained_payload->>'name' from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('V3','2026-12-01T09:10:00Z'),
  'p3','2026-12-01T09:10:00Z','update','2026-12-01T09:00:00Z')),'V2','winner replay returns the retained loser');
select is((select payload->>'name' from public.projects),'V3','newest version is active');
-- An older edit arrives late: it loses, the server keeps V3 and returns the loser.
select is((select payload->>'name' from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('Late','2026-12-01T09:07:00Z'),
  'p4','2026-12-01T09:07:00Z','update','2026-12-01T09:00:00Z')),'V3','late older edit leaves the newest active');
select is((select retained_payload->>'name' from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('Late','2026-12-01T09:07:00Z'),
  'p4','2026-12-01T09:07:00Z','update','2026-12-01T09:00:00Z')),'Late','the losing version is returned');
select is((select count(*) from public.projects),1::bigint,'still one project row');
-- Same content from a stale base is not a conflict.
select is((select conflict_detected from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('V3','2026-12-01T09:10:00Z'),
  'p5','2026-12-01T09:10:00Z','update','2026-12-01T08:00:00Z')),false,'identical content never conflicts');
-- Delete is a newer version; a stale edit after it loses and is retained.
select is((select deleted_at from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('V3','2026-12-01T09:20:00Z',true),
  'p6','2026-12-01T09:20:00Z','delete','2026-12-01T09:10:00Z')),'2026-12-01T09:20:00Z'::timestamptz,'delete tombstones the project');
select is((select conflict_detected from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('Edit after','2026-12-01T09:15:00Z'),
  'p7','2026-12-01T09:15:00Z','update','2026-12-01T09:10:00Z')),true,'older edit against a newer tombstone conflicts');
select is((select deleted_at from public.projects),'2026-12-01T09:20:00Z'::timestamptz,'tombstone stays active against the older edit');
-- Restore (undo): a newer version with no deletedAt clears the tombstone.
select is((select deleted_at from public.apply_project_change_v1('project',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',tests.project_version('V3','2026-12-01T09:30:00Z'),
  'p8','2026-12-01T09:30:00Z','update','2026-12-01T09:20:00Z')),null,'a newer version restores the project');
-- Items follow the same rule.
select is((select conflict_detected from public.apply_project_change_v1('project_item',
  'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',tests.item_version('B1','2026-12-01T09:00:00Z'),
  'i1','2026-12-01T09:00:00Z','create',null)),false,'item created');
select is((select conflict_detected from public.apply_project_change_v1('project_item',
  'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',tests.item_version('B2','2026-12-01T09:05:00Z'),
  'i2','2026-12-01T09:05:00Z','update','2026-12-01T09:00:00Z')),false,'item edit from the known base');
select is((select retained_payload->>'title' from public.apply_project_change_v1('project_item',
  'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',tests.item_version('B3','2026-12-01T09:10:00Z'),
  'i3','2026-12-01T09:10:00Z','update','2026-12-01T09:00:00Z')),'B2','item stale-base edit retains the loser');
select is((select retained_payload->>'title' from public.apply_project_change_v1('project_item',
  'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',tests.item_version('Old','2026-12-01T09:01:00Z'),
  'i4','2026-12-01T09:01:00Z','update','2026-12-01T08:00:00Z')),'Old','older item version is returned as the loser');
select is((select payload->>'title' from public.project_items),'B3','newest item version is active');
select is((select count(*) from public.project_items),1::bigint,'still one item row');
select * from finish();
rollback;
