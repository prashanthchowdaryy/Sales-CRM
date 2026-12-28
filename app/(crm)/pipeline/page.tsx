import { redirect } from "next/navigation";
import { db } from "@/lib/supabase";
import { refOptions, workspaceId } from "@/lib/data";

const stages = ["new","researching","qualified","persona","ready","attempted","connected","interested","follow_up","meeting_booked","meeting_completed","nurture","disqualified"];
const pretty = (s: string) => s.replaceAll("_", " ");

async function move(form: FormData) {
  "use server";
  const { error } = await (await db()).from("contact_campaigns").upsert({ workspace_id: await workspaceId(), contact_id: form.get("contact_id"), campaign_id: form.get("campaign_id"), stage: form.get("stage") });
  redirect("/pipeline" + (error ? "?m=" + encodeURIComponent(error.message) : ""));
}

export default async function Pipeline({ searchParams }: { searchParams: Promise<{ m?: string }> }) {
  const { m } = await searchParams, sb = await db();
  const refs = await refOptions([["contact_id","","ref:contacts"],["campaign_id","","ref:campaigns"]]);
  const { data } = await sb.from("contact_campaigns").select("*").limit(200);
  const rows = await Promise.all((data ?? []).map(async (r) => ({ ...r, blocked: (await sb.rpc("is_blocked", { p_contact: r.contact_id, p_campaign: r.campaign_id })).data !== false })));
  const select = "min-h-11 rounded-md border bg-white px-2";
  const name = (col: string, id: string) => refs[col].find((o) => o.id === id)?.label;
  return (
    <div className="space-y-4">
      <h1 className="text-xl font-semibold">Pipeline</h1>
      {m && <p role="alert" className="text-red-700">{m}</p>}
      <form action={move} className="flex flex-wrap gap-2">
        {["contact_id","campaign_id"].map((c) => <select key={c} name={c} required className={select}><option value="">{c === "contact_id" ? "Contact" : "Campaign"}</option>{refs[c].map((o) => <option key={o.id} value={o.id}>{o.label}</option>)}</select>)}
        <select name="stage" className={select}>{stages.map((s) => <option key={s} value={s}>{pretty(s)}</option>)}</select>
        <button>Add or move</button>
      </form>
      <div className="flex gap-3 overflow-x-auto pb-3">
        {stages.map((s) => <section key={s} className="w-56 shrink-0 rounded-lg bg-slate-100 p-3">
          <h2 className="mb-2 font-medium capitalize">{pretty(s)}</h2>
          {rows.filter((r) => r.stage === s).map((r) => <div key={r.contact_id + r.campaign_id} className="mb-2 rounded-md border bg-white p-3 text-sm">
            <strong>{name("contact_id", r.contact_id)}</strong><p>{name("campaign_id", r.campaign_id)}</p>
            {r.blocked && <p className="text-red-700">DNC: do not contact</p>}
          </div>)}
        </section>)}
      </div>
    </div>
  );
}
