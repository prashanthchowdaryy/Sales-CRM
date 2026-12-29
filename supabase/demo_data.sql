-- Demo data: 6 campaigns, 78 leads, calls, follow-ups, meetings, email templates and objections. All names and numbers are made up.
-- Run this after creating your account in the app. Dates are set around the day you run it. To delete it later, run remove_demo_data.sql.
do $$
declare ws uuid; d0 date := (now() at time zone 'Asia/Kolkata')::date;
begin
  select m.workspace_id into ws from workspace_members m join auth.users u on u.id=m.user_id order by u.last_sign_in_at desc nulls last limit 1;
  if ws is null then raise exception 'Create your account in the app first, then run this file'; end if;
  if exists(select 1 from campaigns where workspace_id=ws and name like 'Demo - %') then raise exception 'Demo data is already loaded'; end if;
  create temp table t_c(k text,name text,client text,product text,geo text,icp jsonb,id uuid default gen_random_uuid()) on commit drop;
  insert into t_c(k,name,client,product,geo,icp) values
('payroll','Demo - Payroll for manufacturers','Northline Payroll','Payroll and compliance software','India','{"industries": "Manufacturers, 200 to 2,000 employees", "titles": "HR Head, Plant HR Manager, CFO"}'),
('cloud','Demo - Cloud migration US','Cobalt Cloud','Cloud migration services','United States','{"industries": "Mid-size firms, 100 to 1,000 employees", "titles": "IT Director, CTO, VP Infrastructure"}'),
('security','Demo - Security audits UAE','Verity Shield','Security audits and testing','UAE','{"industries": "Banks, logistics and healthcare groups", "titles": "CISO, IT Manager, Head of Risk"}'),
('erp','Demo - ERP for food distributors','Harvest ERP','ERP for food distribution','India','{"industries": "Food and beverage distributors with 3 or more depots", "titles": "Owner, Operations Head, Supply Chain Head"}'),
('support','Demo - Support outsourcing US','BrightDesk Support','Outsourced customer support','United States','{"industries": "Online stores with 5,000 or more orders a month", "titles": "Head of CX, COO, Founder"}'),
('staffing','Demo - Nurse staffing UK','Medilink Staffing','Temporary nurse staffing','United Kingdom','{"industries": "Care homes and private clinics", "titles": "Director of Nursing, Home Manager, HR Lead"}');
  create temp table t_l(k text,c text,company text,domain text,industry text,city text,country text,employees int,full_name text,title text,email text,phone text,email_status text,stage text,co uuid default gen_random_uuid(),id uuid default gen_random_uuid()) on commit drop;
  insert into t_l(k,c,company,domain,industry,city,country,employees,full_name,title,email,phone,email_status,stage) values
('l001','payroll','Sahyadri Castings','sahyadricastings.example','Manufacturing','Pune','India',120,'Anil Deshmukh','HR Head','anil.deshmukh@sahyadricastings.example','+91 00000 00001','unverified','researching'),
('l002','payroll','Deccan Auto Parts','deccanautoparts.example','Manufacturing','Coimbatore','India',240,'Sunita Rao','Plant HR Manager','sunita.rao@deccanautoparts.example','+91 00000 00002','verified','ready'),
('l003','payroll','Trident Fasteners','tridentfasteners.example','Manufacturing','Ahmedabad','India',600,'Vikram Chawla','CFO','vikram.chawla@tridentfasteners.example','+91 00000 00003','verified','interested'),
('l004','payroll','Malwa Textiles','malwatextiles.example','Manufacturing','Hyderabad','India',240,'Pooja Bansal','HR Head','pooja.bansal@malwatextiles.example','+91 00000 00004','verified','follow_up'),
('l005','payroll','Konkan Packaging','konkanpackaging.example','Manufacturing','Nashik','India',600,'Harish Kulkarni','Plant HR Manager','harish.kulkarni@konkanpackaging.example','+91 00000 00005','verified','meeting_booked'),
('l006','payroll','Vindhya Tubes','vindhyatubes.example','Manufacturing','Pune','India',600,'Nisha Verma','CFO','nisha.verma@vindhyatubes.example','+91 00000 00006','verified','connected'),
('l007','payroll','Godavari Plastics','godavariplastics.example','Manufacturing','Coimbatore','India',900,'Rakesh Pillai','HR Head','rakesh.pillai@godavariplastics.example','+91 00000 00007','verified','attempted'),
('l008','payroll','Aravalli Tyres','aravallityres.example','Manufacturing','Ahmedabad','India',240,'Deepa Menon','Plant HR Manager','deepa.menon@aravallityres.example','+91 00000 00008','verified','follow_up'),
('l009','payroll','Sutlej Steel Works','sutlejsteelworks.example','Manufacturing','Hyderabad','India',600,'Sanjay Gokhale','CFO','sanjay.gokhale@sutlejsteelworks.example','+91 00000 00009','verified','ready'),
('l010','payroll','Nandi Bearings','nandibearings.example','Manufacturing','Nashik','India',600,'Farah Siddiqui','HR Head','farah.siddiqui@nandibearings.example','+91 00000 00010','verified','nurture'),
('l011','payroll','Coastal Ceramics','coastalceramics.example','Manufacturing','Pune','India',900,'Manoj Reddy','Plant HR Manager','manoj.reddy@coastalceramics.example','+91 00000 00011','verified','interested'),
('l012','payroll','Pragati Forge','pragatiforge.example','Manufacturing','Coimbatore','India',120,'Lata Krishnan','CFO','lata.krishnan@pragatiforge.example',null,'unverified','new'),
('l013','payroll','Satpura Cables','satpuracables.example','Manufacturing','Ahmedabad','India',900,'Ashok Bhatt','HR Head','ashok.bhatt@satpuracables.example','+91 00000 00013','unverified','researching'),
('l014','cloud','Lakeside Freight','lakesidefreight.example','Mid-size business','Columbus','United States',600,'Karen Whitlock','IT Director','karen.whitlock@lakesidefreight.example','+1 614 555 0114','unverified','new'),
('l015','cloud','Harlow Insurance Group','harlowinsurancegroup.example','Mid-size business','Denver','United States',900,'Dale Hutchins','CTO','dale.hutchins@harlowinsurancegroup.example','+1 303 555 0115','verified','ready'),
('l016','cloud','Pine Ridge Dental','pineridgedental.example','Mid-size business','Charlotte','United States',240,'Monica Reyes','VP Infrastructure','monica.reyes@pineridgedental.example','+1 704 555 0116','verified','interested'),
('l017','cloud','Summit Title Co','summittitleco.example','Mid-size business','Portland','United States',900,'Trevor Lang','IT Director','trevor.lang@summittitleco.example','+1 614 555 0117','verified','follow_up'),
('l018','cloud','Keystone Fabrication','keystonefabrication.example','Mid-size business','Omaha','United States',120,'Alicia Benton','CTO','alicia.benton@keystonefabrication.example','+1 303 555 0118','verified','meeting_booked'),
('l019','cloud','Blue Heron Credit Union','blueheroncreditunion.example','Mid-size business','Columbus','United States',350,'Greg Paulson','VP Infrastructure','greg.paulson@blueheroncreditunion.example','+1 704 555 0119','verified','connected'),
('l020','cloud','Redwood Property Partners','redwoodpropertypartners.example','Mid-size business','Denver','United States',900,'Danielle Marsh','IT Director','danielle.marsh@redwoodpropertypartners.example','+1 614 555 0120','verified','attempted'),
('l021','cloud','Iron Gate Supply','irongatesupply.example','Mid-size business','Charlotte','United States',600,'Victor Osei','CTO','victor.osei@irongatesupply.example','+1 303 555 0121','verified','follow_up'),
('l022','cloud','Copperfield Law','copperfieldlaw.example','Mid-size business','Portland','United States',120,'Heather Quinn','VP Infrastructure','heather.quinn@copperfieldlaw.example','+1 704 555 0122','verified','ready'),
('l023','cloud','Meadowbrook Schools','meadowbrookschools.example','Mid-size business','Omaha','United States',350,'Louis Grant','IT Director','louis.grant@meadowbrookschools.example','+1 614 555 0123','verified','nurture'),
('l024','cloud','Larkspur Foods','larkspurfoods.example','Mid-size business','Columbus','United States',350,'Tara Simmons','CTO','tara.simmons@larkspurfoods.example','+1 303 555 0124','verified','interested'),
('l025','cloud','Granite State Tools','granitestatetools.example','Mid-size business','Denver','United States',900,'Neil Brandt','VP Infrastructure','neil.brandt@granitestatetools.example',null,'unverified','researching'),
('l026','cloud','Westfall Engineering','westfallengineering.example','Mid-size business','Charlotte','United States',240,'Joanna Pike','IT Director','joanna.pike@westfallengineering.example','+1 614 555 0126','verified','meeting_completed'),
('l027','security','Gulf Harbour Logistics','gulfharbourlogistics.example','Banking and logistics','Dubai','UAE',600,'Omar Farouk','CISO','omar.farouk@gulfharbourlogistics.example','+971 00 000 0027','unverified','researching'),
('l028','security','Oasis Private Bank','oasisprivatebank.example','Banking and logistics','Abu Dhabi','UAE',350,'Layla Haddad','IT Manager','layla.haddad@oasisprivatebank.example','+971 00 000 0028','verified','ready'),
('l029','security','Al Noor Clinics','alnoorclinics.example','Banking and logistics','Sharjah','UAE',350,'Rashid Karim','Head of Risk','rashid.karim@alnoorclinics.example','+971 00 000 0029','verified','interested'),
('l030','security','Desert Line Transport','desertlinetransport.example','Banking and logistics','Dubai','UAE',240,'Nadia Saleh','CISO','nadia.saleh@desertlinetransport.example','+971 00 000 0030','verified','follow_up'),
('l031','security','Palm Crest Hotels','palmcresthotels.example','Banking and logistics','Abu Dhabi','UAE',240,'Yusuf Rahman','IT Manager','yusuf.rahman@palmcresthotels.example','+971 00 000 0031','verified','meeting_booked'),
('l032','security','Marina Trade Finance','marinatradefinance.example','Banking and logistics','Sharjah','UAE',600,'Hana Aziz','Head of Risk','hana.aziz@marinatradefinance.example','+971 00 000 0032','verified','connected'),
('l033','security','Falcon Air Cargo','falconaircargo.example','Banking and logistics','Dubai','UAE',900,'Tariq Mansour','CISO','tariq.mansour@falconaircargo.example','+971 00 000 0033','verified','attempted'),
('l034','security','Pearl Insurance','pearlinsurance.example','Banking and logistics','Abu Dhabi','UAE',900,'Dina Khalil','IT Manager','dina.khalil@pearlinsurance.example','+971 00 000 0034','verified','follow_up'),
('l035','security','Dune Energy Services','duneenergyservices.example','Banking and logistics','Sharjah','UAE',600,'Samir Nasser','Head of Risk','samir.nasser@duneenergyservices.example','+971 00 000 0035','verified','ready'),
('l036','security','Creekside Retail','creeksideretail.example','Banking and logistics','Dubai','UAE',350,'Reem Yousef','CISO','reem.yousef@creeksideretail.example','+971 00 000 0036','verified','nurture'),
('l037','security','Sandstone Contractors','sandstonecontractors.example','Banking and logistics','Abu Dhabi','UAE',900,'Faisal Anwar','IT Manager','faisal.anwar@sandstonecontractors.example','+971 00 000 0037','verified','interested'),
('l038','security','Horizon Pharma Gulf','horizonpharmagulf.example','Banking and logistics','Sharjah','UAE',600,'Maya Jaber','Head of Risk','maya.jaber@horizonpharmagulf.example',null,'unverified','new'),
('l039','security','Azure Exchange','azureexchange.example','Banking and logistics','Dubai','UAE',350,'Hassan Badr','CISO','hassan.badr@azureexchange.example','+971 00 000 0039','unverified','researching'),
('l040','erp','Annapurna Foods','annapurnafoods.example','Food distribution','Pune','India',240,'Ritu Saxena','Owner','ritu.saxena@annapurnafoods.example','+91 00000 00040','unverified','new'),
('l041','erp','Fresh Basket Traders','freshbaskettraders.example','Food distribution','Coimbatore','India',600,'Gopal Shetty','Operations Head','gopal.shetty@freshbaskettraders.example','+91 00000 00041','verified','ready'),
('l042','erp','Kaveri Beverages','kaveribeverages.example','Food distribution','Ahmedabad','India',120,'Smita Patil','Supply Chain Head','smita.patil@kaveribeverages.example','+91 00000 00042','verified','interested'),
('l043','erp','Spice Route Distributors','spiceroutedistributors.example','Food distribution','Hyderabad','India',120,'Naveen Rathore','Owner','naveen.rathore@spiceroutedistributors.example','+91 00000 00043','verified','follow_up'),
('l044','erp','Himgiri Dairy','himgiridairy.example','Food distribution','Nashik','India',120,'Jaya Thomas','Operations Head','jaya.thomas@himgiridairy.example','+91 00000 00044','verified','meeting_booked'),
('l045','erp','Mango Tree Agencies','mangotreeagencies.example','Food distribution','Pune','India',900,'Kunal Arora','Supply Chain Head','kunal.arora@mangotreeagencies.example','+91 00000 00045','verified','connected'),
('l046','erp','Sunrise Snacks','sunrisesnacks.example','Food distribution','Coimbatore','India',600,'Zoya Khan','Owner','zoya.khan@sunrisesnacks.example','+91 00000 00046','verified','attempted'),
('l047','erp','Konark Provisions','konarkprovisions.example','Food distribution','Ahmedabad','India',350,'Prakash Jadhav','Operations Head','prakash.jadhav@konarkprovisions.example','+91 00000 00047','verified','follow_up'),
('l048','erp','Royal Rice Mart','royalricemart.example','Food distribution','Hyderabad','India',120,'Geeta Pandey','Supply Chain Head','geeta.pandey@royalricemart.example','+91 00000 00048','verified','ready'),
('l049','erp','Green Valley Exports','greenvalleyexports.example','Food distribution','Nashik','India',900,'Imtiaz Shaikh','Owner','imtiaz.shaikh@greenvalleyexports.example','+91 00000 00049','verified','nurture'),
('l050','erp','Metro Cold Chain','metrocoldchain.example','Food distribution','Pune','India',900,'Shalini Dutta','Operations Head','shalini.dutta@metrocoldchain.example','+91 00000 00050','verified','interested'),
('l051','erp','Shree Oils','shreeoils.example','Food distribution','Coimbatore','India',600,'Mohan Naidu','Supply Chain Head','mohan.naidu@shreeoils.example',null,'unverified','researching'),
('l052','erp','Daily Bread Supply','dailybreadsupply.example','Food distribution','Ahmedabad','India',120,'Tanvi Shah','Owner','tanvi.shah@dailybreadsupply.example','+91 00000 00052','verified','meeting_completed'),
('l053','support','Fern and Oak Home','fernandoakhome.example','Online retail','Columbus','United States',120,'Curtis Webb','Head of CX','curtis.webb@fernandoakhome.example','+1 614 555 0153','unverified','researching'),
('l054','support','Trailhead Gear','trailheadgear.example','Online retail','Denver','United States',600,'Elena Vargas','COO','elena.vargas@trailheadgear.example','+1 303 555 0154','verified','ready'),
('l055','support','Lumen Skincare','lumenskincare.example','Online retail','Charlotte','United States',600,'Marcus Holt','Founder','marcus.holt@lumenskincare.example','+1 704 555 0155','verified','interested'),
('l056','support','Paws Pantry','pawspantry.example','Online retail','Portland','United States',600,'Paige Donovan','Head of CX','paige.donovan@pawspantry.example','+1 614 555 0156','verified','follow_up'),
('l057','support','Bolt Bike Co','boltbikeco.example','Online retail','Omaha','United States',900,'Sam Keller','COO','sam.keller@boltbikeco.example','+1 303 555 0157','verified','meeting_booked'),
('l058','support','Mosaic Prints','mosaicprints.example','Online retail','Columbus','United States',240,'Renee Foster','Founder','renee.foster@mosaicprints.example','+1 704 555 0158','verified','connected'),
('l059','support','Nestling Baby','nestlingbaby.example','Online retail','Denver','United States',120,'Ivan Petrov','Head of CX','ivan.petrov@nestlingbaby.example','+1 614 555 0159','verified','attempted'),
('l060','support','Velvet Bean Coffee','velvetbeancoffee.example','Online retail','Charlotte','United States',120,'Beth Lawson','COO','beth.lawson@velvetbeancoffee.example','+1 303 555 0160','verified','follow_up'),
('l061','support','Tidewater Swim','tidewaterswim.example','Online retail','Portland','United States',600,'Omar Haddad','Founder','omar.haddad@tidewaterswim.example','+1 704 555 0161','verified','ready'),
('l062','support','Orchard Lane Gifts','orchardlanegifts.example','Online retail','Omaha','United States',120,'Claire Dunn','Head of CX','claire.dunn@orchardlanegifts.example','+1 614 555 0162','verified','nurture'),
('l063','support','Kindred Candles','kindredcandles.example','Online retail','Columbus','United States',120,'Jason Rudd','COO','jason.rudd@kindredcandles.example','+1 303 555 0163','verified','interested'),
('l064','support','Summit Socks','summitsocks.example','Online retail','Denver','United States',350,'Leah Stone','Founder','leah.stone@summitsocks.example',null,'unverified','new'),
('l065','support','Cobbler Box','cobblerbox.example','Online retail','Charlotte','United States',240,'Phil Navarro','Head of CX','phil.navarro@cobblerbox.example','+1 614 555 0165','unverified','researching'),
('l066','staffing','Willowbrook Care','willowbrookcare.example','Healthcare','Leeds','United Kingdom',240,'Fiona Hartley','Director of Nursing','fiona.hartley@willowbrookcare.example','+44 20 7946 0066','unverified','new'),
('l067','staffing','Ashdown Lodge','ashdownlodge.example','Healthcare','Bristol','United Kingdom',120,'Gareth Pugh','Home Manager','gareth.pugh@ashdownlodge.example','+44 20 7946 0067','verified','ready'),
('l068','staffing','Riverside Clinic Group','riversideclinicgroup.example','Healthcare','Norwich','United Kingdom',600,'Amelia Thornton','HR Lead','amelia.thornton@riversideclinicgroup.example','+44 20 7946 0068','verified','interested'),
('l069','staffing','Oakhaven Homes','oakhavenhomes.example','Healthcare','Cardiff','United Kingdom',350,'Colin Barker','Director of Nursing','colin.barker@oakhavenhomes.example','+44 20 7946 0069','verified','follow_up'),
('l070','staffing','St Clement Care','stclementcare.example','Healthcare','Leeds','United Kingdom',120,'Ruth Ellison','Home Manager','ruth.ellison@stclementcare.example','+44 20 7946 0070','verified','meeting_booked'),
('l071','staffing','Larch Court','larchcourt.example','Healthcare','Bristol','United Kingdom',120,'Owen Prichard','HR Lead','owen.prichard@larchcourt.example','+44 20 7946 0071','verified','connected'),
('l072','staffing','Beacon Hill Nursing','beaconhillnursing.example','Healthcare','Norwich','United Kingdom',900,'Hazel Moffat','Director of Nursing','hazel.moffat@beaconhillnursing.example','+44 20 7946 0072','verified','attempted'),
('l073','staffing','Fairmead House','fairmeadhouse.example','Healthcare','Cardiff','United Kingdom',900,'Stuart Lyle','Home Manager','stuart.lyle@fairmeadhouse.example','+44 20 7946 0073','verified','follow_up'),
('l074','staffing','Northgate Clinic','northgateclinic.example','Healthcare','Leeds','United Kingdom',900,'Nicola Reeve','HR Lead','nicola.reeve@northgateclinic.example','+44 20 7946 0074','verified','ready'),
('l075','staffing','Rosewood Care Group','rosewoodcaregroup.example','Healthcare','Bristol','United Kingdom',600,'Dominic Shaw','Director of Nursing','dominic.shaw@rosewoodcaregroup.example','+44 20 7946 0075','verified','nurture'),
('l076','staffing','Elmstead Lodge','elmsteadlodge.example','Healthcare','Norwich','United Kingdom',240,'Eve Radcliffe','Home Manager','eve.radcliffe@elmsteadlodge.example','+44 20 7946 0076','verified','interested'),
('l077','staffing','Harbour View Care','harbourviewcare.example','Healthcare','Cardiff','United Kingdom',900,'Martin Coyle','HR Lead','martin.coyle@harbourviewcare.example',null,'unverified','researching'),
('l078','staffing','Kingsley Court','kingsleycourt.example','Healthcare','Leeds','United Kingdom',240,'Jill Prescott','Director of Nursing','jill.prescott@kingsleycourt.example','+44 20 7946 0078','verified','meeting_completed');
  insert into campaigns(id,workspace_id,name,client_name,product,geography,icp) select id,ws,name,client,product,geo,icp from t_c;
  insert into companies(id,workspace_id,name,domain,industry,city,country,employees) select co,ws,company,domain,industry,city,country,employees from t_l;
  insert into contacts(id,workspace_id,company_id,full_name,title,email,phone,email_status,verified_at) select id,ws,co,full_name,title,email,phone,email_status,case when email_status='verified' then now()-interval '10 days' end from t_l;
  insert into company_campaigns(workspace_id,company_id,campaign_id) select ws,l.co,c.id from t_l l join t_c c on c.k=l.c;
  insert into contact_campaigns(workspace_id,contact_id,campaign_id,stage) select ws,l.id,c.id,l.stage from t_l l join t_c c on c.k=l.c;
  insert into activities(workspace_id,campaign_id,contact_id,type,outcome,summary,feedback,occurred_at)
    select ws,c.id,l.id,'call',v.outcome,v.summary,v.feedback,least(now()-interval '5 minutes',(d0+v.d+v.t::time) at time zone 'Asia/Kolkata') from (values
('l003','No answer',null,null,-7,'15:08'),
('l003','Interested','Payroll takes three people four days each month. Wants to see the contractor module.','Contractor payroll is the pain, budget opens in April',-1,'13:14'),
('l004','No answer',null,null,-6,'15:12'),
('l004','Call back requested','In a plant audit, asked for a call later this week.',null,-1,'14:21'),
('l005','Meeting booked','Agreed to a 30 minute demo with the plant head.','Decision with HR and plant head together',0,'15:28'),
('l006','No answer',null,null,-6,'15:20'),
('l006','Connected','Uses Excel plus a local consultant. Will check with the CFO.','CFO must approve any new tool',0,'16:35'),
('l007','No answer',null,null,-7,'15:24'),
('l007','No answer',null,null,-5,'11:42'),
('l008','Send information','Asked for pricing for 600 workers.','Wants pricing per worker, not per user',-5,'12:49'),
('l010','No answer',null,null,-6,'15:36'),
('l010','Not interested','Signed a two-year contract last month.','Locked with a competitor until 2028',-1,'14:03'),
('l011','Interested','Payroll takes three people four days each month. Wants to see the contractor module.','Contractor payroll is the pain, budget opens in April',0,'15:10'),
('l013','No answer',null,null,-7,'15:48'),
('l013','Wrong number',null,null,-5,'11:24'),
('l016','No answer',null,null,-7,'15:08'),
('l016','Interested','Two servers are out of warranty. Wants a fixed quote.','Fixed price matters more than speed',-1,'13:14'),
('l017','No answer',null,null,-6,'15:12'),
('l017','Call back requested','Walking into a meeting, try again after lunch.',null,0,'14:21'),
('l018','Meeting booked','Will bring the finance lead to the call.','Finance lead wants a cost comparison',0,'15:28'),
('l019','No answer',null,null,-6,'15:20'),
('l019','Connected','Renewal is in March, worth another talk in January.','Hosting renewal falls in March',-5,'16:35'),
('l020','No answer',null,null,-7,'15:24'),
('l020','No answer',null,null,-5,'11:42'),
('l021','Send information','Asked for a case study from a similar firm.','Wants proof from the same industry',-1,'12:49'),
('l023','No answer',null,null,-6,'15:36'),
('l023','Not interested','Finished their move this summer.','Already moved to the cloud in 2026',0,'14:03'),
('l024','Interested','Two servers are out of warranty. Wants a fixed quote.','Fixed price matters more than speed',0,'15:10'),
('l026','Meeting booked','Will bring the finance lead to the call.','Finance lead wants a cost comparison',-11,'16:00'),
('l026','No answer',null,null,-7,'15:48'),
('l029','No answer',null,null,-7,'15:08'),
('l029','Interested','External audit is due in February and they are not ready.','Needs the report before the February audit',0,'13:14'),
('l030','No answer',null,null,-6,'15:12'),
('l030','Call back requested','Asked to call after the board meeting.',null,0,'14:21'),
('l031','Meeting booked','Risk head will join. Wants scope and timeline.','Asked for scope, price and timeline',0,'15:28'),
('l032','No answer',null,null,-6,'15:20'),
('l032','Connected','Last test was two years ago.','No test in two years, no budget owner yet',-5,'16:35'),
('l033','No answer',null,null,-7,'15:24'),
('l033','No answer',null,null,-1,'11:42'),
('l034','Send information','Wants a sample report.','Sample report decides the next step',-1,'12:49'),
('l036','No answer',null,null,-6,'15:36'),
('l036','Not interested','Group office handles all audits.','Buying happens at group level',0,'14:03'),
('l037','Interested','External audit is due in February and they are not ready.','Needs the report before the February audit',-5,'15:10'),
('l039','No answer',null,null,-7,'15:48'),
('l039','Wrong number',null,null,-1,'11:24'),
('l042','No answer',null,null,-7,'15:08'),
('l042','Interested','Lost stock to expiry last month. Wants to see batch tracking.','Expiry loss is the main reason to buy',0,'13:14'),
('l043','No answer',null,null,-6,'15:12'),
('l043','Call back requested','Busy with festival orders, call next week.',null,-5,'14:21'),
('l044','Meeting booked','Owner agreed to a demo at the main depot.','Wants an on-site demo',0,'15:28'),
('l045','No answer',null,null,-6,'15:20'),
('l045','Connected','Runs four depots on separate sheets.','Four depots, no single stock view',-1,'16:35'),
('l046','No answer',null,null,-7,'15:24'),
('l046','No answer',null,null,-1,'11:42'),
('l047','Send information','Asked for a feature list in Hindi.','Needs Hindi screens for depot staff',0,'12:49'),
('l049','No answer',null,null,-6,'15:36'),
('l049','Not interested','Happy with current billing software.','Sees ERP as too big for now',-5,'14:03'),
('l050','Interested','Lost stock to expiry last month. Wants to see batch tracking.','Expiry loss is the main reason to buy',-5,'15:10'),
('l052','Meeting booked','Owner agreed to a demo at the main depot.','Wants an on-site demo',-11,'16:00'),
('l052','No answer',null,null,-7,'15:48'),
('l055','No answer',null,null,-7,'15:08'),
('l055','Interested','Weekend tickets wait until Monday. Wants a trial month.','Would start with weekends only',-5,'13:14'),
('l056','No answer',null,null,-6,'15:12'),
('l056','Call back requested','Holiday rush, call in the new year.',null,-5,'14:21'),
('l057','Meeting booked','COO wants to meet the team lead.','Wants to meet the actual agents',0,'15:28'),
('l058','No answer',null,null,-6,'15:20'),
('l058','Connected','Gets about 900 tickets a week.','Volume doubles in December',-1,'16:35'),
('l059','No answer',null,null,-7,'15:24'),
('l059','No answer',null,null,0,'11:42'),
('l060','Send information','Asked for rates per agent.','Comparing per-ticket and per-agent prices',0,'12:49'),
('l062','No answer',null,null,-6,'15:36'),
('l062','Not interested','Keeps support in house on principle.','Will not outsource',-5,'14:03'),
('l063','Interested','Weekend tickets wait until Monday. Wants a trial month.','Would start with weekends only',-1,'15:10'),
('l065','No answer',null,null,-7,'15:48'),
('l065','Wrong number',null,null,0,'11:24'),
('l068','No answer',null,null,-7,'15:08'),
('l068','Interested','Six night shifts unfilled this week.','Night cover is the gap',-5,'13:14'),
('l069','No answer',null,null,-6,'15:12'),
('l069','Call back requested','On the ward, asked for a call at 4 pm.',null,-1,'14:21'),
('l070','Meeting booked','Wants to cover onboarding checks.','Onboarding checks are the main worry',0,'15:28'),
('l071','No answer',null,null,-6,'15:20'),
('l071','Connected','Uses two agencies now, both slow.','Current agencies take three days',0,'16:35'),
('l072','No answer',null,null,-7,'15:24'),
('l072','No answer',null,null,0,'11:42'),
('l073','Send information','Asked for the rate card.','Rate card first, then a call',-5,'12:49'),
('l075','No answer',null,null,-6,'15:36'),
('l075','Not interested','Only uses the approved supplier list.','Must be on the supplier list',-1,'14:03'),
('l076','Interested','Six night shifts unfilled this week.','Night cover is the gap',-1,'15:10'),
('l078','Meeting booked','Wants to cover onboarding checks.','Onboarding checks are the main worry',-11,'16:00'),
('l078','No answer',null,null,-7,'15:48')) v(k,outcome,summary,feedback,d,t) join t_l l on l.k=v.k join t_c c on c.k=l.c;
  insert into follow_ups(workspace_id,campaign_id,contact_id,note,due_at,created_by)
    select ws,c.id,l.id,v.note,case when v.d=0 then least(now()-interval '1 minute',(d0+v.t::time) at time zone 'Asia/Kolkata') else (d0+v.d+v.t::time) at time zone 'Asia/Kolkata' end,null from (values
('l003','Call',0,'09:30'),
('l004','Call',1,'15:00'),
('l006','Call',2,'10:00'),
('l007','Call',0,'09:30'),
('l008','Send information',1,'10:00'),
('l010','Call',59,'10:00'),
('l011','Call',1,'11:30'),
('l016','Call',-1,'09:30'),
('l017','Call',1,'12:00'),
('l019','Call',2,'10:00'),
('l020','Call',1,'10:00'),
('l021','Send information',0,'09:30'),
('l023','Call',59,'10:00'),
('l024','Call',0,'09:30'),
('l029','Call',1,'11:30'),
('l030','Call',1,'16:00'),
('l032','Call',2,'10:00'),
('l033','Call',0,'09:30'),
('l034','Send information',1,'10:00'),
('l036','Call',59,'10:00'),
('l037','Call',-1,'09:30'),
('l042','Call',0,'09:30'),
('l043','Call',1,'15:00'),
('l045','Call',2,'10:00'),
('l046','Call',1,'10:00'),
('l047','Send information',0,'09:30'),
('l049','Call',59,'10:00'),
('l050','Call',1,'11:30'),
('l055','Call',-1,'09:30'),
('l056','Call',1,'12:00'),
('l058','Call',2,'10:00'),
('l059','Call',0,'09:30'),
('l060','Send information',1,'10:00'),
('l062','Call',59,'10:00'),
('l063','Call',0,'09:30'),
('l068','Call',1,'11:30'),
('l069','Call',1,'16:00'),
('l071','Call',2,'10:00'),
('l072','Call',1,'10:00'),
('l073','Send information',0,'09:30'),
('l075','Call',59,'10:00'),
('l076','Call',-1,'09:30')) v(k,note,d,t) join t_l l on l.k=v.k join t_c c on c.k=l.c;
  insert into meetings(workspace_id,campaign_id,contact_id,title,starts_at,status) select ws,c.id,l.id,v.title,(d0+v.d+v.t::time) at time zone 'Asia/Kolkata',v.status from (values
('l005','Intro call: Konkan Packaging',2,'11:00','scheduled'),
('l018','Intro call: Keystone Fabrication',6,'20:30','scheduled'),
('l026','Intro call: Westfall Engineering',-6,'16:00','completed'),
('l031','Intro call: Palm Crest Hotels',1,'12:30','scheduled'),
('l044','Intro call: Himgiri Dairy',7,'15:00','scheduled'),
('l052','Intro call: Daily Bread Supply',-6,'16:00','completed'),
('l057','Intro call: Bolt Bike Co',8,'21:00','scheduled'),
('l070','Intro call: St Clement Care',2,'17:30','scheduled'),
('l078','Intro call: Kingsley Court',-6,'16:00','completed')) v(k,title,d,t,status) join t_l l on l.k=v.k join t_c c on c.k=l.c;
  insert into templates(workspace_id,campaign_id,name,subject,body) select ws,c.id,v.name,v.subject,v.body from (values
('payroll','Demo email 1: Payroll for manufacturers','Payroll days at {company}','Hi {first_name},

Many factories still spend several days a month on payroll, PF and ESI sheets. Northline Payroll was built to shorten that.

How does {company} run it today?

Your name'),
('payroll','Demo email 2: Payroll for manufacturers','Following up, {first_name}','Hi {first_name},

I wrote last week about payroll and compliance software. Would a 15 minute call this week be useful, or is the timing wrong?

Your name'),
('payroll','Demo email 3: Payroll for manufacturers','Should I close this, {first_name}?','Hi {first_name},

I have not heard back, so I will leave it here. If payroll and compliance software comes up later at {company}, just reply to this email.

Your name'),
('cloud','Demo email 1: Cloud migration US','Quick question for {company}','Hi {first_name},

I work with Cobalt Cloud. Teams like {company} usually speak to us about cloud migration services.

Is this something you look after as {title}, or should I ask someone else?

Your name'),
('cloud','Demo email 2: Cloud migration US','Following up, {first_name}','Hi {first_name},

I wrote last week about cloud migration services. Would a 15 minute call this week be useful, or is the timing wrong?

Your name'),
('cloud','Demo email 3: Cloud migration US','Should I close this, {first_name}?','Hi {first_name},

I have not heard back, so I will leave it here. If cloud migration services comes up later at {company}, just reply to this email.

Your name'),
('security','Demo email 1: Security audits UAE','Quick question for {company}','Hi {first_name},

I work with Verity Shield. Teams like {company} usually speak to us about security audits and testing.

Is this something you look after as {title}, or should I ask someone else?

Your name'),
('security','Demo email 2: Security audits UAE','Following up, {first_name}','Hi {first_name},

I wrote last week about security audits and testing. Would a 15 minute call this week be useful, or is the timing wrong?

Your name'),
('security','Demo email 3: Security audits UAE','Should I close this, {first_name}?','Hi {first_name},

I have not heard back, so I will leave it here. If security audits and testing comes up later at {company}, just reply to this email.

Your name'),
('erp','Demo email 1: ERP for food distributors','Quick question for {company}','Hi {first_name},

I work with Harvest ERP. Teams like {company} usually speak to us about ERP for food distribution.

Is this something you look after as {title}, or should I ask someone else?

Your name'),
('erp','Demo email 2: ERP for food distributors','Following up, {first_name}','Hi {first_name},

I wrote last week about ERP for food distribution. Would a 15 minute call this week be useful, or is the timing wrong?

Your name'),
('erp','Demo email 3: ERP for food distributors','Should I close this, {first_name}?','Hi {first_name},

I have not heard back, so I will leave it here. If ERP for food distribution comes up later at {company}, just reply to this email.

Your name'),
('support','Demo email 1: Support outsourcing US','Quick question for {company}','Hi {first_name},

I work with BrightDesk Support. Teams like {company} usually speak to us about outsourced customer support.

Is this something you look after as {title}, or should I ask someone else?

Your name'),
('support','Demo email 2: Support outsourcing US','Following up, {first_name}','Hi {first_name},

I wrote last week about outsourced customer support. Would a 15 minute call this week be useful, or is the timing wrong?

Your name'),
('support','Demo email 3: Support outsourcing US','Should I close this, {first_name}?','Hi {first_name},

I have not heard back, so I will leave it here. If outsourced customer support comes up later at {company}, just reply to this email.

Your name'),
('staffing','Demo email 1: Nurse staffing UK','Quick question for {company}','Hi {first_name},

I work with Medilink Staffing. Teams like {company} usually speak to us about temporary nurse staffing.

Is this something you look after as {title}, or should I ask someone else?

Your name'),
('staffing','Demo email 2: Nurse staffing UK','Following up, {first_name}','Hi {first_name},

I wrote last week about temporary nurse staffing. Would a 15 minute call this week be useful, or is the timing wrong?

Your name'),
('staffing','Demo email 3: Nurse staffing UK','Should I close this, {first_name}?','Hi {first_name},

I have not heard back, so I will leave it here. If temporary nurse staffing comes up later at {company}, just reply to this email.

Your name')) v(c,name,subject,body) join t_c c on c.k=v.c;
  insert into objections(workspace_id,objection,reply) select ws,v.o,v.r from (values
('Demo: We already have a vendor','That makes sense. What is one thing you wish they did better? If nothing comes to mind, can I check back before the renewal?'),
('Demo: Send me an email','Happy to. So I send the right thing, which matters more to you: cost, time or risk?'),
('Demo: No budget right now','Understood. When does the next budget open? I can send what you need a month before that.'),
('Demo: I am busy','I will be quick. Is 10 minutes tomorrow morning better, or the afternoon?'),
('Demo: How did you get my number?','Our research team found it through a business data provider. If you prefer, I can remove it now.')) v(o,r);
  insert into dnc_records(workspace_id,kind,value,reason) select ws,'email',email,'Demo: asked not to be contacted' from t_l where k='l009' union all select ws,'phone',phone,'Demo: asked not to be called' from t_l where k='l022';
end $$;
