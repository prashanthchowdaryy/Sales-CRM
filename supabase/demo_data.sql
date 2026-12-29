do $$
declare ws uuid; camp uuid[]; co uuid; ct uuid; i int;
  companies_ text[] := array['Demo Retail Co','Demo Foods','Demo Logistics','Demo Fintech','Demo Pharma','Demo Motors','Demo EduTech','Demo Realty','Demo Textiles','Demo Cloudworks','Demo Energy','Demo Health'];
  people text[] := array['Asha Demo','Ravi Demo','Neha Demo','Kiran Demo','Meera Demo','Arjun Demo','Divya Demo','Vikram Demo','Sana Demo','Rahul Demo','Priya Demo','Imran Demo'];
  cities text[] := array['Mumbai','Bengaluru','Hyderabad','Pune'];
  titles text[] := array['Head of Sales','CEO','Sales Director','Operations Head'];
  stages text[] := array['new','ready','attempted','connected','interested','meeting_booked'];
begin
  select m.workspace_id into ws from workspace_members m join auth.users u on u.id=m.user_id order by u.last_sign_in_at desc nulls last limit 1;
  if exists(select 1 from campaigns where workspace_id=ws and name like 'Demo %') then raise exception 'Demo data is already loaded'; end if;
  with x as (insert into campaigns(workspace_id,name,client_name,product,geography)
    values (ws,'Demo CRM Outreach','Demo Client A','CRM software','India'),(ws,'Demo HR Payroll','Demo Client B','Payroll platform','South India'),(ws,'Demo Cloud Services','Demo Client C','Cloud migration','Mumbai and Pune')
    returning id) select array_agg(id) into camp from x;
  for i in 1..12 loop
    insert into companies(workspace_id,name,domain,industry,city,country,employees)
      values(ws,companies_[i],'demo'||i||'.example','Demo industry',cities[1+i%4],'India',50*i) returning id into co;
    insert into contacts(workspace_id,company_id,full_name,title,email,phone)
      values(ws,co,people[i],titles[1+i%4],'contact'||i||'@demo'||i||'.example','+91 00000 000'||lpad(i::text,2,'0')) returning id into ct;
    insert into company_campaigns(workspace_id,company_id,campaign_id) values(ws,co,camp[1+(i-1)%3]);
    insert into contact_campaigns(workspace_id,contact_id,campaign_id,stage) values(ws,ct,camp[1+(i-1)%3],stages[1+(i-1)%6]);
    if (i-1)%6 >= 2 then
      insert into activities(workspace_id,campaign_id,contact_id,type,outcome,summary,occurred_at)
        values(ws,camp[1+(i-1)%3],ct,'call',(array['No answer','Connected','Interested','Meeting booked'])[(i-1)%6-1],'Demo call note',now()-((i%6)||' days')::interval);
      insert into follow_ups(workspace_id,campaign_id,contact_id,due_at,note) values(ws,camp[1+(i-1)%3],ct,now()-interval '2 hours','Call back requested');
    end if;
    if (i-1)%6 = 5 then
      insert into meetings(workspace_id,campaign_id,contact_id,title,starts_at) values(ws,camp[1+(i-1)%3],ct,'Demo meeting with '||people[i],now()+interval '2 days');
    end if;
  end loop;
  insert into templates(workspace_id,campaign_id,name,subject,body) values(ws,camp[1],'Demo intro','Quick question for {company}','Hi {first_name},'||chr(10)||chr(10)||'As {title} at {company}, would a 15-minute call next week be useful?');
  insert into objections(workspace_id,objection,reply) values(ws,'Demo: We already have a tool','What is one thing you wish it did better?'),(ws,'Demo: Send me an email','Sure. Which problem should I focus it on?');
  insert into dnc_records(workspace_id,kind,value,reason) values(ws,'email','contact1@demo1.example','Demo restriction');
end $$;
