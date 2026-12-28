create type member_role as enum ('owner','admin','sdr','viewer');
create table workspaces(id uuid primary key default gen_random_uuid(), name text not null, created_at timestamptz default now());
create table workspace_members(workspace_id uuid references workspaces on delete cascade, user_id uuid references auth.users on delete cascade, role member_role not null, primary key(workspace_id,user_id));
create table campaigns(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, name text not null, client_name text not null, product text, geography text,
  status text not null default 'active' check(status in('active','paused','archived')), icp jsonb not null default '{}', created_at timestamptz default now(), unique(workspace_id,id));
create table companies(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, name text not null, domain text, industry text, city text, country text, employees int, created_at timestamptz default now(), deleted_at timestamptz, unique(workspace_id,id));
create unique index on companies(workspace_id,lower(domain)) where deleted_at is null;
create table contacts(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, company_id uuid not null, full_name text not null, title text, email text, phone text,
  email_status text not null default 'unverified', phone_status text not null default 'unverified', created_at timestamptz default now(), deleted_at timestamptz, unique(workspace_id,id),
  foreign key(workspace_id,company_id) references companies(workspace_id,id));
create table company_campaigns(workspace_id uuid not null references workspaces, company_id uuid, campaign_id uuid, stage text not null default 'new', primary key(company_id,campaign_id),
  foreign key(workspace_id,company_id) references companies(workspace_id,id), foreign key(workspace_id,campaign_id) references campaigns(workspace_id,id));
create table contact_campaigns(workspace_id uuid not null references workspaces, contact_id uuid, campaign_id uuid, stage text not null default 'new', primary key(contact_id,campaign_id),
  foreign key(workspace_id,contact_id) references contacts(workspace_id,id), foreign key(workspace_id,campaign_id) references campaigns(workspace_id,id));
create table activities(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, campaign_id uuid not null, contact_id uuid not null, type text not null, outcome text, summary text, occurred_at timestamptz default now(),
  foreign key(workspace_id,campaign_id) references campaigns(workspace_id,id), foreign key(workspace_id,contact_id) references contacts(workspace_id,id));
create table follow_ups(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, campaign_id uuid not null, contact_id uuid not null, due_at timestamptz not null, note text, completed_at timestamptz,
  foreign key(workspace_id,campaign_id) references campaigns(workspace_id,id), foreign key(workspace_id,contact_id) references contacts(workspace_id,id));
create table dnc_records(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, campaign_id uuid, kind text not null check(kind in('email','phone','domain','company')), value text not null, reason text not null, active boolean not null default true, created_by uuid default auth.uid(), created_at timestamptz default now(),
  foreign key(workspace_id,campaign_id) references campaigns(workspace_id,id));
create table audit_logs(id bigint generated always as identity primary key, workspace_id uuid not null, actor uuid default auth.uid(), table_name text, action text, old_row jsonb, new_row jsonb, at timestamptz default now());

create function has_role(ws uuid, roles member_role[]) returns boolean language sql stable security definer set search_path=public as
$$ select exists(select 1 from workspace_members where workspace_id=ws and user_id=auth.uid() and role=any(roles)) $$;

create function new_user() returns trigger language plpgsql security definer set search_path=public as $$
declare ws uuid; begin
  insert into workspaces(name) values('My workspace') returning id into ws;
  insert into workspace_members values(ws,new.id,'owner'); return new; end $$;
create trigger on_signup after insert on auth.users for each row execute function new_user();

alter table workspaces enable row level security;
create policy read on workspaces for select using(has_role(id,'{owner,admin,sdr,viewer}'));
alter table workspace_members enable row level security;
create policy read on workspace_members for select using(has_role(workspace_id,'{owner,admin,sdr,viewer}'));
alter table audit_logs enable row level security;
create policy read on audit_logs for select using(has_role(workspace_id,'{owner,admin}'));
do $$ declare t text; begin
  foreach t in array array['campaigns','companies','contacts','company_campaigns','contact_campaigns','activities','follow_ups','dnc_records'] loop
    execute format('alter table %I enable row level security',t);
    execute format($p$create policy read on %I for select using(has_role(workspace_id,'{owner,admin,sdr,viewer}'))$p$,t);
    execute format($p$create policy ins on %I for insert with check(has_role(workspace_id,'{owner,admin,sdr}'))$p$,t);
    execute format($p$create policy upd on %I for update using(has_role(workspace_id,%L)) with check(has_role(workspace_id,%L))$p$,t,
      case when t='dnc_records' then '{owner,admin}' else '{owner,admin,sdr}' end, case when t='dnc_records' then '{owner,admin}' else '{owner,admin,sdr}' end);
  end loop; end $$;

-- No delete policies: records cannot be hard-deleted through the app.
create function audit() returns trigger language plpgsql security definer set search_path=public as $$ begin
  insert into audit_logs(workspace_id,table_name,action,old_row,new_row) values(new.workspace_id,tg_table_name,tg_op,case when tg_op='UPDATE' then to_jsonb(old) end,to_jsonb(new)); return new; end $$;
create trigger audit_dnc after insert or update on dnc_records for each row execute function audit();
create trigger audit_campaign after insert or update on campaigns for each row execute function audit();

create function block_dnc() returns trigger language plpgsql security definer set search_path=public as $$ begin
  if new.stage in ('ready','attempted','connected','interested','follow_up','meeting_booked') and exists(
    select 1 from contacts c join companies co on co.id=c.company_id join dnc_records d on d.workspace_id=c.workspace_id
    where c.id=new.contact_id and d.active and (d.campaign_id is null or d.campaign_id=new.campaign_id) and (
      (d.kind='email' and lower(d.value)=lower(c.email)) or
      (d.kind='phone' and right(regexp_replace(d.value,'\D','','g'),10)=right(regexp_replace(c.phone,'\D','','g'),10)) or
      (d.kind='domain' and (lower(d.value)=lower(co.domain) or lower(split_part(c.email,'@',2))=lower(d.value))) or
      (d.kind='company' and lower(trim(d.value))=lower(trim(co.name)))))
  then raise exception 'Blocked by DNC'; end if; return new; end $$;
create trigger dnc_guard before insert or update on contact_campaigns for each row execute function block_dnc();
