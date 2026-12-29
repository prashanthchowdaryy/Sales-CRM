import Link from "next/link";
import { redirect } from "next/navigation";
import { db } from "@/lib/supabase";
import { workspaceId } from "@/lib/data";

const outcomes: Record<string, { stage: string; days?: number }> = {
  "No answer": { stage: "attempted", days: 1 }, "Call back requested": { stage: "follow_up", days: 2 }, "Connected": { stage: "connected" },
  "Interested": { stage: "interested", days: 2 }, "Not interested": { stage: "nurture" }, "DNC request": { stage: "disqualified" } };

function nextDate(days: number) {
  const d = new Date(Date.now() + 19800000); d.setUTCDate(d.getUTCDate() + days);
  while ([0, 6].includes(d.getUTCDay())) d.setUTCDate(d.getUTCDate() + 1);
  return d.toISOString().slice(0, 10) + "T10:00:00+05:30";
}

async function log(contact_id: string, campaign_id: string, form: FormData) {
  "use server";
  const sb = await db(), workspace_id = await workspaceId(), outcome = String(form.get("outcome"));
  const rule = outcomes[outcome], key = { workspace_id, contact_id, campaign_id };
  const check = (r: { error: { message: string } | null }) => { if (r.error) redirect("/today?m=" + encodeURIComponent(r.error.message)); };
  check(await sb.from("activities").insert({ ...key, type: "call", outcome }));
  check(await sb.from("follow_ups").update({ completed_at: new Date().toISOString() }).match(key).is("completed_at", null));
  if (rule.days) check(await sb.from("follow_ups").insert({ ...key, due_at: nextDate(rule.days), note: outcome }));
  check(await sb.from("contact_campaigns").upsert({ ...key, stage: rule.stage }));
  if (outcome === "DNC request") {
    const { data: c } = await sb.from("contacts").select("phone,email").eq("id", contact_id).single();
    for (const kind of ["phone", "email"] as const) if (c?.[kind]) check(await sb.from("dnc_records").insert({ workspace_id, kind, value: c[kind], reason: "Requested on call" }));
  }
  redirect("/today?m=Logged");
}

export default async function Today({ searchParams }: { searchParams: Promise<{ i?: string; m?: string }> }) {
  const { i, m } = await searchParams, sb = await db();
  const [due, links, calls] = await Promise.all([
    sb.from("follow_ups").select("contact_id,campaign_id,due_at,note").is("completed_at", null).lte("due_at", new Date().toISOString()).order("due_at"),
    sb.from("contact_campaigns").select("contact_id,campaign_id").in("stage", ["new", "ready"]),
    sb.from("activities").select("contact_id,campaign_id").eq("type", "call")]);
  const id = (r: any) => r.contact_id + r.campaign_id;
  const called = new Set((calls.data ?? []).map(id));
  const dayStart = new Date(new Date(Date.now() + 19800000).toISOString().slice(0, 10) + "T00:00:00+05:30");
  const rank = (r: any) => new Date(r.due_at) < dayStart ? 0 : 1;
  const all: any[] = [...(due.data ?? []).sort((a, b) => rank(a) - rank(b)).map((r) => ({ ...r, why: rank(r) ? "Due today" : "Overdue" })),
    ...(links.data ?? []).filter((r) => !called.has(id(r))).map((r) => ({ ...r, why: "Fresh prospect" }))];
  const queue: any[] = [];
  const flags = await Promise.all(all.map((r) => sb.rpc("is_blocked", { p_contact: r.contact_id, p_campaign: r.campaign_id })));
  all.forEach((r, k) => { if (flags[k].data === false && !queue.some((q) => id(q) === id(r))) queue.push(r); });
  const n = queue.length ? (Number(i) || 0) % queue.length : 0, item = queue[n];
  const c: any = item && (await sb.from("contacts").select("full_name,title,phone,companies(name)").eq("id", item.contact_id).single()).data;
  return (
    <div className="max-w-xl space-y-4">
      <h1>My day</h1>
      {m && <p role="status">{m}</p>}
      {!c ? <p className="panel">Your queue is clear. Add prospects in Pipeline.</p> : <section className="panel space-y-3">
        <p className="text-slate-500">{n + 1} of {queue.length}. {item.why}{item.note ? `: ${item.note}` : ""}</p>
        <h2 className="text-xl font-semibold">{c.full_name}</h2><p>{c.title} {c.companies?.name}</p>
        {c.phone ? <a href={`tel:${c.phone}`} className="block rounded-lg bg-[var(--navy)] p-3 text-center font-medium text-white">Call {c.phone}</a> : <p>No phone number added.</p>}
        <p className="font-medium">Log the outcome</p>
        <form action={log.bind(null, item.contact_id, item.campaign_id)} className="grid grid-cols-2 gap-2">
          {Object.keys(outcomes).map((o) => <button key={o} name="outcome" value={o}>{o}</button>)}
        </form>
        <div className="flex justify-between"><Link href="/objections" target="_blank" className="underline">Objection library</Link><Link href={`/today?i=${n + 1}`} className="font-medium underline">Next</Link></div>
      </section>}
    </div>
  );
}
