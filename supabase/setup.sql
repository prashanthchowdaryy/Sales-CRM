-- New project? Run this one file instead of 001 to 004. It is the same four files joined together.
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
create table meetings(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, campaign_id uuid not null, contact_id uuid not null, title text not null, starts_at timestamptz not null, link text,
  status text not null default 'scheduled' check(status in('scheduled','confirmed','completed','rescheduled','cancelled','no_show')),
  foreign key(workspace_id,campaign_id) references campaigns(workspace_id,id), foreign key(workspace_id,contact_id) references contacts(workspace_id,id));
alter table meetings enable row level security;
create policy read on meetings for select using(has_role(workspace_id,'{owner,admin,sdr,viewer}'));
create policy ins on meetings for insert with check(has_role(workspace_id,'{owner,admin,sdr}'));
create policy upd on meetings for update using(has_role(workspace_id,'{owner,admin,sdr}')) with check(has_role(workspace_id,'{owner,admin,sdr}'));
create unique index on contacts(workspace_id,lower(email)) where email is not null and deleted_at is null;

create function is_blocked(p_contact uuid, p_campaign uuid) returns boolean language sql stable set search_path=public as $$
 select exists(select 1 from contacts c join companies co on co.id=c.company_id join dnc_records d on d.workspace_id=c.workspace_id
 where c.id=p_contact and d.active and (d.campaign_id is null or d.campaign_id=p_campaign) and (
 (d.kind='email' and lower(d.value)=lower(c.email)) or
 (d.kind='phone' and right(regexp_replace(d.value,'\D','','g'),10)=right(regexp_replace(c.phone,'\D','','g'),10)) or
 (d.kind='domain' and (lower(d.value)=lower(co.domain) or lower(split_part(c.email,'@',2))=lower(d.value))) or
 (d.kind='company' and lower(trim(d.value))=lower(trim(co.name))))) $$;
create function block_outreach() returns trigger language plpgsql as $$ begin
 if is_blocked(new.contact_id,new.campaign_id) then raise exception 'Blocked by DNC'; end if; return new; end $$;
create trigger dnc_follow before insert on follow_ups for each row execute function block_outreach();
create trigger dnc_meet before insert on meetings for each row execute function block_outreach();
create table templates(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, campaign_id uuid not null, name text not null, subject text not null, body text not null, created_at timestamptz default now(), foreign key(workspace_id,campaign_id) references campaigns(workspace_id,id));
create table objections(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, objection text not null, reply text not null, created_at timestamptz default now());
do $$ declare t text; begin foreach t in array array['templates','objections'] loop
  execute format('alter table %I enable row level security',t);
  execute format($p$create policy read on %I for select using(has_role(workspace_id,'{owner,admin,sdr,viewer}'))$p$,t);
  execute format($p$create policy ins on %I for insert with check(has_role(workspace_id,'{owner,admin,sdr}'))$p$,t);
end loop; end $$;
alter table meetings add column created_at timestamptz default now();
alter table contacts add column verified_at timestamptz;
-- Speed, call notes and team access. Safe to run on a database that already holds data.
alter table activities add column if not exists feedback text;
alter table follow_ups add column if not exists created_by uuid default auth.uid();

-- 1. Access rules: look up the user's workspaces once per query, not once per row.
create or replace function my_workspaces(roles member_role[]) returns setof uuid language sql stable security definer set search_path=public as
$$ select workspace_id from workspace_members where user_id=auth.uid() and role=any(roles) $$;
do $$ declare t text; w text; begin
  foreach t in array array['campaigns','companies','contacts','company_campaigns','contact_campaigns','activities','follow_ups','dnc_records','meetings','templates','objections'] loop
    execute format('drop policy if exists read on %I',t); execute format('drop policy if exists ins on %I',t); execute format('drop policy if exists upd on %I',t);
    execute format($p$create policy read on %I for select using(workspace_id = any(array(select my_workspaces('{owner,admin,sdr,viewer}'))))$p$,t);
    execute format($p$create policy ins on %I for insert with check(workspace_id = any(array(select my_workspaces('{owner,admin,sdr}'))))$p$,t);
    if t not in ('templates','objections') then
      w := case when t='dnc_records' then '{owner,admin}' else '{owner,admin,sdr}' end;
      execute format($p$create policy upd on %I for update using(workspace_id = any(array(select my_workspaces(%L)))) with check(workspace_id = any(array(select my_workspaces(%L))))$p$,t,w,w);
    end if;
  end loop; end $$;

-- 2. Indexes for the lists, the call queue and the do-not-contact check.
create index if not exists contacts_recent on contacts(workspace_id,created_at desc);
create index if not exists contacts_company on contacts(workspace_id,company_id);
create index if not exists contacts_phone10 on contacts(workspace_id,(right(regexp_replace(phone,'\D','','g'),10)));
create index if not exists contacts_mail_domain on contacts(workspace_id,(lower(split_part(email,'@',2))));
create index if not exists companies_recent on companies(workspace_id,created_at desc);
create index if not exists companies_name on companies(workspace_id,(lower(trim(name))));
create index if not exists activities_recent on activities(workspace_id,occurred_at desc);
create index if not exists activities_contact on activities(contact_id,campaign_id,occurred_at desc);
create index if not exists follow_ups_open on follow_ups(workspace_id,due_at) where completed_at is null;
create index if not exists follow_ups_contact on follow_ups(contact_id,campaign_id) where completed_at is null;
create index if not exists meetings_start on meetings(workspace_id,starts_at);
create index if not exists contact_campaigns_stage on contact_campaigns(workspace_id,campaign_id,stage);
create index if not exists dnc_active on dnc_records(workspace_id,kind) where active;

-- 3. Everyone on the do-not-contact list, worked out in one go. An empty campaign_id means every campaign.
create or replace function blocked_contacts() returns table(contact_id uuid, campaign_id uuid) language sql stable set search_path=public as $$
  select c.id,d.campaign_id from dnc_records d join contacts c on c.workspace_id=d.workspace_id and lower(c.email)=lower(d.value) where d.active and d.kind='email'
  union select c.id,d.campaign_id from dnc_records d join contacts c on c.workspace_id=d.workspace_id and right(regexp_replace(c.phone,'\D','','g'),10)=right(regexp_replace(d.value,'\D','','g'),10) where d.active and d.kind='phone'
  union select c.id,d.campaign_id from dnc_records d join contacts c on c.workspace_id=d.workspace_id and lower(split_part(c.email,'@',2))=lower(d.value) where d.active and d.kind='domain'
  union select c.id,d.campaign_id from dnc_records d join companies co on co.workspace_id=d.workspace_id and lower(co.domain)=lower(d.value) join contacts c on c.workspace_id=co.workspace_id and c.company_id=co.id where d.active and d.kind='domain'
  union select c.id,d.campaign_id from dnc_records d join companies co on co.workspace_id=d.workspace_id and lower(trim(co.name))=lower(trim(d.value)) join contacts c on c.workspace_id=co.workspace_id and c.company_id=co.id where d.active and d.kind='company' $$;

-- 4. My day. A lead on one person's screen is held for them for 15 minutes, so two people never call the same lead.
create table if not exists lead_holds(contact_id uuid, campaign_id uuid, workspace_id uuid not null references workspaces, user_id uuid not null default auth.uid(), held_at timestamptz not null default now(), primary key(contact_id,campaign_id));
alter table lead_holds enable row level security;
drop policy if exists team on lead_holds;
create policy team on lead_holds for all using(workspace_id = any(array(select my_workspaces('{owner,admin,sdr}')))) with check(workspace_id = any(array(select my_workspaces('{owner,admin,sdr}'))));

-- Follow-ups go to the person who set them. After a day overdue, anyone in the team can pick them up.
create or replace function my_due() returns setof follow_ups language sql stable set search_path=public as
$$ select * from follow_ups where completed_at is null and due_at<=now() and (created_by is null or created_by=auth.uid() or due_at<now()-interval '1 day') $$;

create or replace function call_queue(p_i int default 0) returns jsonb language plpgsql set search_path=public as $$
declare day0 timestamptz := date_trunc('day',now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata'; q record; n int; tries int := 0; begin
  loop
    with b as materialized (select * from blocked_contacts()),
    a as (select contact_id,campaign_id,due_at,note,case when due_at<day0 then 0 else 1 end r from my_due()
      union all select l.contact_id,l.campaign_id,null,null,2 from contact_campaigns l where l.stage in('new','ready') and not exists(select 1 from activities x where x.contact_id=l.contact_id and x.campaign_id=l.campaign_id and x.type='call')),
    u as (select distinct on(contact_id,campaign_id) * from a order by contact_id,campaign_id,r,due_at),
    f as (select u.* from u where not exists(select 1 from b where b.contact_id=u.contact_id and (b.campaign_id is null or b.campaign_id=u.campaign_id))
      and not exists(select 1 from lead_holds h where h.contact_id=u.contact_id and h.campaign_id=u.campaign_id and h.user_id<>auth.uid() and h.held_at>now()-interval '15 minutes')),
    k as (select f.*,row_number() over(order by r,due_at,contact_id,campaign_id)-1 pos,count(*) over() total from f)
    select k.*,c.full_name,c.title,c.phone,c.workspace_id ws,co.name company,g.name campaign into q
      from k join contacts c on c.id=k.contact_id join companies co on co.id=c.company_id join campaigns g on g.id=k.campaign_id where k.pos=mod(greatest(p_i,0),k.total::int);
    if not found then return jsonb_build_object('total',0); end if;
    if not (q.ws = any(array(select my_workspaces('{owner,admin,sdr}')))) then exit; end if; -- viewers look without holding
    insert into lead_holds(contact_id,campaign_id,workspace_id) values(q.contact_id,q.campaign_id,q.ws)
      on conflict(contact_id,campaign_id) do update set user_id=auth.uid(),held_at=now() where lead_holds.user_id=auth.uid() or lead_holds.held_at<now()-interval '15 minutes';
    get diagnostics n = row_count; tries := tries+1; exit when n>0 or tries>5;
  end loop;
  return jsonb_build_object('total',q.total,'pos',q.pos,'contact_id',q.contact_id,'campaign_id',q.campaign_id,'due_at',q.due_at,'note',q.note,'why',(array['Overdue','Due today','Fresh prospect'])[q.r+1],
    'full_name',q.full_name,'title',q.title,'phone',q.phone,'company',q.company,'campaign',q.campaign,
    'history',(select coalesce(jsonb_agg(h),'[]') from (select occurred_at,outcome,summary,feedback from activities x where x.contact_id=q.contact_id and x.campaign_id=q.campaign_id and x.type='call' order by occurred_at desc limit 3) h));
end $$;

-- Saves the call, closes old follow-ups, sets the next one and moves the stage. All of it saves, or none of it does.
create or replace function log_call(p_contact uuid,p_campaign uuid,p_outcome text,p_stage text,p_due timestamptz default null,p_note text default null,p_summary text default null,p_feedback text default null) returns void language plpgsql set search_path=public as $$
declare c contacts; begin
  select * into c from contacts where id=p_contact; if not found then raise exception 'Contact not found'; end if;
  insert into activities(workspace_id,campaign_id,contact_id,type,outcome,summary,feedback) values(c.workspace_id,p_campaign,p_contact,'call',p_outcome,nullif(trim(p_summary),''),nullif(trim(p_feedback),''));
  update follow_ups set completed_at=now() where contact_id=p_contact and campaign_id=p_campaign and completed_at is null;
  if p_due is not null then insert into follow_ups(workspace_id,campaign_id,contact_id,due_at,note) values(c.workspace_id,p_campaign,p_contact,p_due,coalesce(nullif(trim(p_note),''),p_outcome)); end if;
  insert into contact_campaigns(workspace_id,contact_id,campaign_id,stage) values(c.workspace_id,p_contact,p_campaign,p_stage)
    on conflict(contact_id,campaign_id) do update set stage=excluded.stage
    -- a missed call must not pull an interested lead back down the pipeline
    where not (excluded.stage in('attempted','connected') and contact_campaigns.stage in('interested','follow_up','meeting_booked','meeting_completed')) and not (excluded.stage='attempted' and contact_campaigns.stage='connected');
  if p_outcome='DNC request' then
    insert into dnc_records(workspace_id,kind,value,reason) select c.workspace_id,k,v,'Requested on call' from (values('phone',c.phone),('email',c.email)) x(k,v) where coalesce(v,'')<>'';
  end if;
  delete from lead_holds where contact_id=p_contact and campaign_id=p_campaign;
end $$;

-- 5. One query each for the pipeline, email drafts, home page, weekly report and alerts.
create or replace function pipeline_board() returns table(contact_id uuid,campaign_id uuid,stage text,contact text,campaign text,blocked boolean,stage_total bigint) language sql stable set search_path=public as $$
  with b as materialized (select * from blocked_contacts()),
  p as (select l.contact_id,l.campaign_id,l.stage,c.full_name,row_number() over(partition by l.stage order by c.created_at desc,c.id) n,count(*) over(partition by l.stage) t from contact_campaigns l join contacts c on c.id=l.contact_id)
  select p.contact_id,p.campaign_id,p.stage,p.full_name,g.name,exists(select 1 from b where b.contact_id=p.contact_id and (b.campaign_id is null or b.campaign_id=p.campaign_id)),p.t
  from p join campaigns g on g.id=p.campaign_id where p.n<=50 order by p.n $$;
create or replace function draft_contacts(p_campaign uuid) returns table(id uuid,full_name text,title text,email text,company text) language sql stable set search_path=public as $$
  with b as materialized (select * from blocked_contacts())
  select c.id,c.full_name,c.title,c.email,co.name from contact_campaigns l join contacts c on c.id=l.contact_id join companies co on co.id=c.company_id
  where l.campaign_id=p_campaign and l.stage<>'disqualified' and coalesce(c.email,'')<>'' and not exists(select 1 from b where b.contact_id=c.id and (b.campaign_id is null or b.campaign_id=p_campaign)) order by c.created_at,c.id limit 100 $$;
create or replace function home_stats() returns jsonb language sql stable set search_path=public as $$
  select jsonb_build_object('campaigns',(select count(*) from campaigns where status='active'),'companies',(select count(*) from companies where deleted_at is null),'contacts',(select count(*) from contacts where deleted_at is null),
   'meetings',(select count(*) from meetings where starts_at>=now() and status in('scheduled','confirmed')),'due_count',(select count(*) from my_due()),
   'due',(select coalesce(jsonb_agg(d),'[]') from (select f.id,f.due_at,c.full_name from my_due() f join contacts c on c.id=f.contact_id order by f.due_at limit 5) d),
   'calls',(select coalesce(jsonb_object_agg(d,n),'{}') from (select ((occurred_at at time zone 'Asia/Kolkata')::date)::text d,count(*) n from activities where type='call' and occurred_at>=now()-interval '8 days' group by 1) x)) $$;
create or replace function weekly_report() returns table(id uuid,name text,client_name text,calls bigint,connections bigint,booked bigint,no_shows bigint) language sql stable set search_path=public as $$
  select g.id,g.name,g.client_name,coalesce(a.n,0),coalesce(a.k,0),
    (select count(*) from meetings m where m.campaign_id=g.id and m.created_at>=now()-interval '7 days'),
    (select count(*) from meetings m where m.campaign_id=g.id and m.status='no_show' and m.starts_at between now()-interval '7 days' and now())
  from campaigns g left join (select campaign_id,count(*) n,count(*) filter(where outcome in('Connected','Interested','Not interested','Send information','Meeting booked','Call back requested','DNC request')) k
    from activities where type='call' and occurred_at>=now()-interval '7 days' group by 1) a on a.campaign_id=g.id order by g.name $$;
create or replace function stale_interested() returns table(contact_id uuid,campaign_id uuid,full_name text) language sql stable set search_path=public as $$
  select l.contact_id,l.campaign_id,c.full_name from contact_campaigns l join contacts c on c.id=l.contact_id where l.stage='interested'
   and not exists(select 1 from activities a where a.contact_id=l.contact_id and a.campaign_id=l.campaign_id and a.occurred_at>=now()-interval '7 days') order by c.full_name $$;

-- 6. Lead lists: one call imports a whole sheet, creates missing companies and puts people in the campaign.
create or replace function import_contacts(p_workspace uuid,p_rows jsonb) returns jsonb language plpgsql security definer set search_path=public as $$
declare r record; co uuid; ct uuid; g uuid; k int; added int := 0; linked int := 0; errs jsonb := '[]'; begin
  -- runs with full rights for speed, so permission is checked here and every query below stays inside p_workspace
  if p_workspace is null or not (p_workspace = any(array(select my_workspaces('{owner,admin,sdr}')))) then raise exception 'You do not have permission to add records'; end if;
  for r in select (x.o-1)::int n,trim(x.v->>'full_name') name,trim(x.v->>'company') company,nullif(trim(x.v->>'title'),'') title,nullif(trim(x.v->>'email'),'') email,nullif(trim(x.v->>'phone'),'') phone,nullif(trim(x.v->>'campaign'),'') campaign
    from jsonb_array_elements(p_rows) with ordinality x(v,o) loop
    begin
      if coalesce(r.name,'')='' then raise exception 'Name is required'; end if;
      if coalesce(r.company,'')='' then raise exception 'Company is required'; end if;
      g := null; if r.campaign is not null then
        select count(*),(array_agg(id))[1] into k,g from campaigns where workspace_id=p_workspace and lower(name)=lower(r.campaign);
        if k<>1 then raise exception 'Campaign "%" %',r.campaign,case when k=0 then 'was not found' else 'is ambiguous' end; end if; end if;
      ct := null; if r.email is not null then select id into ct from contacts where workspace_id=p_workspace and lower(email)=lower(r.email) and deleted_at is null and email is not null; end if;
      if ct is not null then
        if g is null then raise exception '% is already added',r.email; end if;
        insert into contact_campaigns(workspace_id,contact_id,campaign_id) values(p_workspace,ct,g) on conflict do nothing; get diagnostics k = row_count;
        if k=0 then raise exception '% is already in this campaign',r.email; end if; linked := linked+1;
      else
        select count(*),(array_agg(id))[1] into k,co from companies where workspace_id=p_workspace and lower(trim(name))=lower(r.company) and deleted_at is null;
        if k>1 then raise exception 'Company "%" is ambiguous',r.company; end if;
        if k=0 then insert into companies(workspace_id,name) values(p_workspace,r.company) returning id into co; end if;
        insert into contacts(workspace_id,company_id,full_name,title,email,phone) values(p_workspace,co,r.name,r.title,r.email,r.phone) returning id into ct;
        if g is not null then insert into contact_campaigns(workspace_id,contact_id,campaign_id) values(p_workspace,ct,g); end if; added := added+1;
      end if;
    exception when others then errs := errs || jsonb_build_object('n',r.n+1,'message',sqlerrm); end;
  end loop; return jsonb_build_object('added',added,'linked',linked,'errors',errs); end $$;

-- 7. Teammates. Invite an email first, and that person joins your workspace when they create their account.
create table if not exists invites(email text primary key check(email=lower(email)), workspace_id uuid not null references workspaces on delete cascade, role member_role not null default 'sdr', created_at timestamptz default now());
alter table invites enable row level security;
drop policy if exists manage on invites;
create policy manage on invites for all using(workspace_id = any(array(select my_workspaces('{owner}')))) with check(workspace_id = any(array(select my_workspaces('{owner}'))));
create or replace function new_user() returns trigger language plpgsql security definer set search_path=public as $$
declare ws uuid; r member_role; begin
  delete from invites where email=lower(new.email) returning workspace_id,role into ws,r;
  if ws is null then insert into workspaces(name) values('My workspace') returning id into ws; r := 'owner'; end if;
  insert into workspace_members values(ws,new.id,r); return new; end $$;

-- Only signed-in people can call these.
do $$ declare f text; begin foreach f in array array['my_workspaces(member_role[])','blocked_contacts()','my_due()','call_queue(int)','log_call(uuid,uuid,text,text,timestamptz,text,text,text)','pipeline_board()','draft_contacts(uuid)','home_stats()','weekly_report()','stale_interested()','import_contacts(uuid,jsonb)'] loop
  execute format('revoke execute on function %s from public,anon',f); execute format('grant execute on function %s to authenticated',f); end loop; end $$;
notify pgrst, 'reload schema';
