create table templates(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, campaign_id uuid not null, name text not null, subject text not null, body text not null, created_at timestamptz default now(), foreign key(workspace_id,campaign_id) references campaigns(workspace_id,id));
create table objections(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references workspaces, objection text not null, reply text not null, created_at timestamptz default now());
do $$ declare t text; begin foreach t in array array['templates','objections'] loop
  execute format('alter table %I enable row level security',t);
  execute format($p$create policy read on %I for select using(has_role(workspace_id,'{owner,admin,sdr,viewer}'))$p$,t);
  execute format($p$create policy ins on %I for insert with check(has_role(workspace_id,'{owner,admin,sdr}'))$p$,t);
end loop; end $$;
alter table meetings add column created_at timestamptz default now();
alter table contacts add column verified_at timestamptz;
