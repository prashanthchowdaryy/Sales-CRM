# GTM Desk

Sales CRM: home, my day, contacts, pipeline, campaigns, companies, calls, follow-ups, meetings, do not contact, email templates and drafts, objections, alerts, weekly report.

## Run it in VS Code
You need [Node.js](https://nodejs.org) 20 or newer and a free [Supabase](https://supabase.com) project.

1. Unzip, then in VS Code choose File > Open Folder and pick the `Sales-CRM` folder.
2. In Supabase, open the SQL Editor and run `supabase/setup.sql`.
   **Already using the old version?** Run only `supabase/migrations/004_speed_and_team.sql`. Your data stays.
3. Copy `.env.example` to a new file named `.env.local`. Paste in the project URL and the anon (public) key from Supabase.
4. In the VS Code terminal:
   ```
   npm install
   npm run dev
   ```
5. Open http://localhost:3000 and create your account.
6. For the demo data, run `supabase/demo_data.sql` in the SQL Editor. It must come after step 5.

`npm run dev` is slower than the real thing, because it rebuilds each screen as you open it. To feel the true speed, run `npm run build` and then `npm start`.

## Demo data
- 6 campaigns, 78 leads, 90 calls with notes and feedback, follow-ups, meetings, 18 email templates and 5 objections. All made up.
- `sample-lists` has 3 more lead lists (12 people each) to try the import: Contacts > Add new > Import. Load the demo data first, because the lists name its campaigns.
- `supabase/remove_demo_data.sql` deletes all of it and keeps your own records.

## Add teammates
Run this in the SQL Editor with their email in small letters, then ask them to create an account with it:
```sql
insert into invites(email, workspace_id, role)
select 'teammate@company.com', workspace_id, 'sdr' from workspace_members where role = 'owner' limit 1;
```
Roles: `admin`, `sdr` (adds and edits) or `viewer` (looks only). Anyone who signs up without an invite gets their own empty workspace and cannot see yours. Keep "Confirm email" switched on in Supabase, so nobody can sign up with someone else's address.

## Import a lead list
Save the sheet as CSV with these headings: Name, Company, Job title, Email, Phone, Campaign. New companies are created for you. People you already have are not added twice. The limit is 500 KB a file, about 5,000 leads.

## Deploy
1. Push the folder to GitHub and import it in Vercel.
2. Add the same variables as in `.env.local`.
3. In Vercel > Settings > Functions, choose the region closest to your Supabase region. This matters most for speed.
4. In Supabase > Authentication > URL Configuration, set the Site URL to your Vercel address.

## What changed in this version
Speed
- My day, Pipeline and Email drafts asked the database about each lead one by one. They now ask once.
- Access rules are checked once per query, not once per row, and the main lists have indexes.
- Contact dropdowns load when a form is opened, not with every page.

Fixes
- Pages could turn blank after saving a form.
- Counts, names and exports went wrong above 1,000 records.
- Two people could get the same lead in My day. A lead is now held for 15 minutes for whoever opened it, and follow-ups go to the person who set them until they are a day overdue.
- "No answer" no longer moves an interested lead back to attempted.
- Search covers all records, not only the latest 200.

Added
- My day: a fold-out line for what was said, feedback, next step and its date.
- Calls: a feedback column.
- Contacts import: a Campaign column.
- Team invites.

## Not built
Excel (.xlsx) import, record editing and detail pages, password reset, assigning a lead to a chosen SDR, a user management screen, sending email from the CRM.
