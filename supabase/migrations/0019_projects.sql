-- 011 Projects: projects and their branches/notes
-- (specs/011-projects/contracts/projects-sync.md).
--
-- Two versioned entities (`project`, `project_item`) written only through
-- apply_project_change_v1: owner from auth.uid(), idempotent per
-- (owner, operation_id), newest updated_at wins, and the losing version is
-- returned when the base version and the content both differ. Task rows are
-- unchanged: the placement is extra payload on the existing task RPC.
-- Additive on 0018_focus_sessions.sql.
begin;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.projects (
  owner uuid not null references auth.users(id) on delete cascade,
  id uuid not null,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  primary key (owner,id),
  constraint projects_payload_is_object
    check (pg_catalog.jsonb_typeof(payload) = 'object')
);
create index projects_owner_updated_idx
  on public.projects(owner,updated_at,id);
create index projects_owner_deleted_idx
  on public.projects(owner,deleted_at,id);

create table public.project_items (
  owner uuid not null references auth.users(id) on delete cascade,
  id uuid not null,
  project_id uuid not null,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  primary key (owner,id),
  constraint project_items_payload_is_object
    check (pg_catalog.jsonb_typeof(payload) = 'object')
);
-- No foreign key to projects: an item may arrive before its project.
create index project_items_owner_project_idx
  on public.project_items(owner,project_id);
create index project_items_owner_updated_idx
  on public.project_items(owner,updated_at,id);

create table public.project_operation_receipts (
  owner uuid not null references auth.users(id) on delete cascade,
  operation_id text not null,
  entity_type text not null check (entity_type in ('project','project_item')),
  entity_id uuid not null,
  kind text not null check (kind in ('create','update','delete')),
  request_payload jsonb not null,
  request_updated_at timestamptz not null,
  result_payload jsonb not null,
  result_updated_at timestamptz not null,
  result_deleted_at timestamptz,
  conflict_detected boolean not null default false,
  retained_payload jsonb,
  retained_updated_at timestamptz,
  retained_deleted_at timestamptz,
  applied_at timestamptz not null default pg_catalog.now(),
  primary key (owner,operation_id),
  constraint project_receipts_operation_not_blank
    check (pg_catalog.btrim(operation_id) <> '')
);
create index project_receipts_entity_idx
  on public.project_operation_receipts(owner,entity_id,applied_at);

-- ---------------------------------------------------------------------------
-- RLS and grants: owners read their rows; only the RPC writes; receipts are
-- an internal replay ledger and are not readable.
-- ---------------------------------------------------------------------------

alter table public.projects enable row level security;
alter table public.project_items enable row level security;
alter table public.project_operation_receipts enable row level security;

revoke all on public.projects from public,anon,authenticated;
revoke all on public.project_items from public,anon,authenticated;
revoke all on public.project_operation_receipts from public,anon,authenticated;

grant select on public.projects to authenticated;
grant select on public.project_items to authenticated;

create policy projects_owner_select on public.projects
  for select to authenticated using (owner = (select auth.uid()));
create policy project_items_owner_select on public.project_items
  for select to authenticated using (owner = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- apply_project_change_v1
-- ---------------------------------------------------------------------------

create function public.apply_project_change_v1(
  p_entity_type text, p_id uuid, p_payload jsonb, p_operation_id text,
  p_updated_at timestamptz, p_kind text, p_base_updated_at timestamptz
) returns table (
  id uuid, owner uuid, entity_type text, payload jsonb, operation_id text,
  updated_at timestamptz, deleted_at timestamptz,
  conflict_detected boolean, retained_payload jsonb,
  retained_updated_at timestamptz, retained_deleted_at timestamptz,
  replayed boolean
)
language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_receipt public.project_operation_receipts%rowtype;
  v_old_payload jsonb;
  v_old_at timestamptz;
  v_old_deleted timestamptz;
  v_found boolean := false;
  v_project_id uuid;
  v_result jsonb;
  v_result_at timestamptz;
  v_result_deleted timestamptz;
  v_conflict boolean := false;
  v_retained jsonb;
  v_retained_at timestamptz;
  v_retained_deleted timestamptz;
  v_apply boolean := false;
begin
  if v_owner is null then
    raise exception using errcode = '42501', message = 'Not authenticated';
  end if;
  if p_entity_type is null or p_entity_type not in ('project','project_item')
     or p_id is null or p_updated_at is null
     or not pg_catalog.isfinite(p_updated_at)
     or p_operation_id is null or pg_catalog.btrim(p_operation_id) = ''
     or pg_catalog.length(p_operation_id) > 128
     or p_kind is null or p_kind not in ('create','update','delete')
     or p_payload is null or pg_catalog.jsonb_typeof(p_payload) <> 'object' then
    raise exception using errcode = '22023', message = 'Invalid project operation';
  end if;
  -- The payload's owner, id and times must match the arguments.
  if p_payload->>'ownerId' is distinct from v_owner::text
     or p_payload->>'id' is distinct from p_id::text
     or (p_payload->>'updatedAt')::timestamptz is distinct from p_updated_at
     or (p_kind = 'delete') is distinct from (p_payload->>'deletedAt' is not null)
     or (p_kind = 'delete'
       and (p_payload->>'deletedAt')::timestamptz is distinct from p_updated_at)
     or p_payload ? '_syncBaseUpdatedAt' then
    raise exception using errcode = '22023', message = 'Invalid project payload';
  end if;
  if p_entity_type = 'project' then
    if pg_catalog.btrim(coalesce(p_payload->>'name','')) = '' then
      raise exception using errcode = '22023', message = 'Invalid project payload';
    end if;
  else
    if p_payload->>'projectId' is null
       or p_payload->>'kind' is null
       or p_payload->>'kind' not in ('branch','note')
       or pg_catalog.btrim(coalesce(p_payload->>'title','')) = ''
       or pg_catalog.jsonb_typeof(p_payload->'sortKey') is distinct from 'number'
       or p_payload->>'parentBranchId' = p_id::text then
      raise exception using errcode = '22023',
        message = 'Invalid project item payload';
    end if;
    v_project_id := (p_payload->>'projectId')::uuid;
  end if;

  -- Locks are always taken in the order operation, entity.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_owner::text || ':project-op:' || p_operation_id,0));
  select * into v_receipt from public.project_operation_receipts r
    where r.owner = v_owner and r.operation_id = p_operation_id;
  if found then
    if v_receipt.entity_type <> p_entity_type or v_receipt.entity_id <> p_id
       or v_receipt.kind <> p_kind or v_receipt.request_payload <> p_payload
       or v_receipt.request_updated_at <> p_updated_at then
      raise exception using errcode = '22023',
        message = 'Project operation ID reused with different content';
    end if;
    return query select v_receipt.entity_id, v_owner, v_receipt.entity_type,
      v_receipt.result_payload, p_operation_id, v_receipt.result_updated_at,
      v_receipt.result_deleted_at, v_receipt.conflict_detected,
      v_receipt.retained_payload, v_receipt.retained_updated_at,
      v_receipt.retained_deleted_at, true;
    return;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      v_owner::text || ':project-entity:' || p_entity_type || ':' || p_id::text,0));
  if p_entity_type = 'project' then
    select p.payload, p.updated_at, p.deleted_at
      into v_old_payload, v_old_at, v_old_deleted
      from public.projects p where p.owner = v_owner and p.id = p_id for update;
    v_found := found;
  else
    select i.payload, i.updated_at, i.deleted_at
      into v_old_payload, v_old_at, v_old_deleted
      from public.project_items i where i.owner = v_owner and i.id = p_id for update;
    v_found := found;
    -- An item's kind and projectId never change.
    if v_found and (v_old_payload->>'kind' is distinct from p_payload->>'kind'
        or v_old_payload->>'projectId' is distinct from p_payload->>'projectId') then
      raise exception using errcode = '22023',
        message = 'Project item kind and project cannot change';
    end if;
  end if;

  if not v_found then
    v_apply := true;
    v_result := p_payload;
    v_result_at := p_updated_at;
    v_result_deleted := case when p_kind = 'delete' then p_updated_at end;
  else
    v_conflict := v_old_at is distinct from p_base_updated_at
      and v_old_payload is distinct from p_payload;
    v_apply := p_updated_at > v_old_at;
    v_result := case when v_apply then p_payload else v_old_payload end;
    v_result_at := case when v_apply then p_updated_at else v_old_at end;
    v_result_deleted := case when v_apply then
      case when p_kind = 'delete' then p_updated_at end else v_old_deleted end;
    if v_conflict then
      v_retained := case when v_apply then v_old_payload else p_payload end;
      v_retained_at := case when v_apply then v_old_at else p_updated_at end;
      v_retained_deleted := case when v_apply then v_old_deleted
        else case when p_kind = 'delete' then p_updated_at end end;
    end if;
  end if;

  if v_apply then
    if p_entity_type = 'project' then
      insert into public.projects(owner,id,payload,updated_at,deleted_at)
      values(v_owner,p_id,p_payload,p_updated_at,v_result_deleted)
      on conflict on constraint projects_pkey do update set
        payload = excluded.payload, updated_at = excluded.updated_at,
        deleted_at = excluded.deleted_at;
    else
      insert into public.project_items(owner,id,project_id,payload,updated_at,
        deleted_at)
      values(v_owner,p_id,v_project_id,p_payload,p_updated_at,v_result_deleted)
      on conflict on constraint project_items_pkey do update set
        payload = excluded.payload, updated_at = excluded.updated_at,
        deleted_at = excluded.deleted_at;
    end if;
  end if;

  insert into public.project_operation_receipts(owner,operation_id,entity_type,
    entity_id,kind,request_payload,request_updated_at,result_payload,
    result_updated_at,result_deleted_at,conflict_detected,retained_payload,
    retained_updated_at,retained_deleted_at)
  values(v_owner,p_operation_id,p_entity_type,p_id,p_kind,p_payload,
    p_updated_at,v_result,v_result_at,v_result_deleted,v_conflict,v_retained,
    v_retained_at,v_retained_deleted);

  return query select p_id, v_owner, p_entity_type, v_result, p_operation_id,
    v_result_at, v_result_deleted, v_conflict, v_retained, v_retained_at,
    v_retained_deleted, false;
end;
$$;

revoke all on function public.apply_project_change_v1(
  text,uuid,jsonb,text,timestamptz,text,timestamptz) from public,anon;
grant execute on function public.apply_project_change_v1(
  text,uuid,jsonb,text,timestamptz,text,timestamptz) to authenticated;

notify pgrst,'reload schema';
commit;
