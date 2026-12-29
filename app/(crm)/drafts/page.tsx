import { db } from "@/lib/supabase";
import Draft from "./draft";
export default async function Drafts({ searchParams }: { searchParams: Promise<{ t?: string }> }) {
  const { t } = await searchParams, sb = await db();
  const { data: templates } = await sb.from("templates").select("*").order("name");
  const tpl = templates?.find((x) => x.id === t);
  const drafts: { id: string; to: string; subject: string; body: string }[] = [];
  if (tpl) {
    const { data } = await sb.rpc("draft_contacts", { p_campaign: tpl.campaign_id });
    for (const c of (data ?? []) as any[]) {
      const v: Record<string, string> = { first_name: c.full_name.split(" ")[0], company: c.company ?? "", title: c.title ?? "your role" };
      const fill = (s: string) => s.replace(/\{(first_name|company|title)\}/g, (_, k) => v[k]);
      drafts.push({ id: c.id, to: c.email, subject: fill(tpl.subject), body: fill(tpl.body) });
    }
  }
  return (
    <div className="max-w-2xl space-y-4">
      <h1>Email drafts</h1>
      <form className="flex gap-2"><select name="t" aria-label="Template" defaultValue={t}>{templates?.map((x) => <option key={x.id} value={x.id}>{x.name}</option>)}</select><button>Generate</button></form>
      {tpl && !drafts.length && <p>No eligible contacts. They need an email, a place in this campaign’s pipeline and no DNC match.</p>}
      {drafts.map(({ id, ...d }) => <Draft key={tpl!.id + id} {...d} />)}
    </div>
  );
}
