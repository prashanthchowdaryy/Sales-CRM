-- Deletes the demo campaigns and the made-up companies and people. Your own records stay.
-- If you added your own people to a demo campaign, move them to another campaign first.
do $$
declare g uuid[]; c uuid[]; co uuid[];
begin
  select coalesce(array_agg(id),'{}') into g from campaigns where name like 'Demo - %';
  select coalesce(array_agg(id),'{}') into co from companies where domain like '%.example';
  select coalesce(array_agg(id),'{}') into c from contacts where company_id=any(co);
  delete from dnc_records where reason like 'Demo: %' or campaign_id=any(g);
  delete from templates where campaign_id=any(g); delete from objections where objection like 'Demo: %';
  delete from lead_holds where campaign_id=any(g) or contact_id=any(c);
  delete from meetings where campaign_id=any(g) or contact_id=any(c); delete from follow_ups where campaign_id=any(g) or contact_id=any(c);
  delete from activities where campaign_id=any(g) or contact_id=any(c);
  delete from contact_campaigns where campaign_id=any(g) or contact_id=any(c); delete from company_campaigns where campaign_id=any(g) or company_id=any(co);
  delete from contacts where id=any(c); delete from companies where id=any(co); delete from campaigns where id=any(g);
end $$;
