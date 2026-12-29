import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { db } from "@/lib/supabase";
import { workspaceId } from "@/lib/data";
import RefSelect from "../ref-select";

const stages = ["new","researching","qualified","persona","ready","attempted","connected","interested","follow_up","meeting_booked","meeting_completed","nurture","disqualified"];
const pretty = (s: string) => s.replaceAll("_", " ");

async function move(form: FormData) {
  "use server";
  const { error } = await (await db()).from("contact_campaigns").upsert({ workspace_id: await workspaceId(), contact_id: form.get("contact_id"), campaign_id: form.get("campaign_id"), stage: form.get("stage") });
  revalidatePath("/", "layout");
  redirect("/pipeline" + (error ? "?m=" + encodeURIComponent(error.message) : ""));
}

export default async function Pipeline({ searchParams }: { searchParams: Promise<{ m?: string }> }) {
  const { m } = await searchParams, { data, error } = await (await db()).rpc("pipeline_board");
  const byStage: Record<string, any[]> = {};
  for (const r of (data ?? []) as any[]) (byStage[r.stage] ??= []).push(r);
  const select = "min-h-11 rounded-md border bg-white px-2";
  return (
    <div className="space-y-4">
      <h1 className="text-xl font-semibold">Pipeline</h1>
      {(m || error) && <p role="alert" className="text-red-700">{m ?? error?.message}</p>}
      <form action={move} className="flex flex-wrap gap-2">
        {["contact_id","campaign_id"].map((c) => <RefSelect key={c} name={c} table={c === "contact_id" ? "contacts" : "campaigns"} placeholder={c === "contact_id" ? "Contact" : "Campaign"} required className={select} />)}
        <select name="stage" className={select}>{stages.map((s) => <option key={s} value={s}>{pretty(s)}</option>)}</select>
        <button>Add or move</button>
      </form>
      <div className="flex gap-3 overflow-x-auto pb-3">
        {stages.map((s) => <section key={s} className="w-56 shrink-0 rounded-lg bg-slate-100 p-3">
          <h2 className="mb-2 font-medium capitalize">{pretty(s)}</h2>
          {(byStage[s] ?? []).map((r) => <div key={r.contact_id + r.campaign_id} className="mb-2 rounded-md border bg-white p-3 text-sm">
            <strong>{r.contact}</strong><p>{r.campaign}</p>
            {r.blocked && <p className="text-red-700">DNC: do not contact</p>}
          </div>)}
          {byStage[s]?.[0].stage_total > 50 && <p className="text-sm text-slate-500">Newest 50 of {byStage[s][0].stage_total}</p>}
        </section>)}
      </div>
    </div>
  );
}
