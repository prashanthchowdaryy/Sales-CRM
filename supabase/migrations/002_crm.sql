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
