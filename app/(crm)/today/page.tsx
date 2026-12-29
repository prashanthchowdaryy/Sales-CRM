import { revalidatePath } from "next/cache";
import Link from "next/link";
import { redirect } from "next/navigation";
import { db } from "@/lib/supabase";

const outcomes: Record<string, { stage: string; days?: number }> = {
  "No answer": { stage: "attempted", days: 1 }, "Call back requested": { stage: "follow_up", days: 2 }, "Connected": { stage: "connected" },
  "Interested": { stage: "interested", days: 2 }, "Not interested": { stage: "nurture" }, "DNC request": { stage: "disqualified" } };

function nextDate(days: number) {
  const d = new Date(Date.now() + 19800000); d.setUTCDate(d.getUTCDate() + days);
  while ([0, 6].includes(d.getUTCDay())) d.setUTCDate(d.getUTCDate() + 1);
  return d.toISOString().slice(0, 10) + "T10:00:00+05:30";
}

async function log(contact_id: string, campaign_id: string, i: number, form: FormData) {
  "use server";
  const outcome = String(form.get("outcome")), rule = outcomes[outcome], text = (k: string) => String(form.get(k) ?? "");
  if (!rule) redirect("/today?m=Choose an outcome");
  const due = outcome === "DNC request" ? null : text("due_at") ? text("due_at") + "+05:30" : rule.days ? nextDate(rule.days) : null;
  const { error } = await (await db()).rpc("log_call", { p_contact: contact_id, p_campaign: campaign_id, p_outcome: outcome, p_stage: rule.stage, p_due: due, p_note: text("next_step"), p_summary: text("summary"), p_feedback: text("feedback") });
  revalidatePath("/", "layout");
  redirect(`/today?i=${i}&m=` + encodeURIComponent(error?.message ?? "Logged"));
}

export default async function Today({ searchParams }: { searchParams: Promise<{ i?: string; m?: string }> }) {
  const { i, m } = await searchParams;
  const { data, error } = await (await db()).rpc("call_queue", { p_i: Number(i) || 0 });
  const c: any = data?.total ? data : null, n = c?.pos ?? 0;
  return (
    <div className="max-w-xl space-y-4">
      <h1>My day</h1>
      {(m || error) && <p role="status">{error?.message ?? m}</p>}
      {!c ? <p className="panel">Your queue is clear. Add prospects in Pipeline.</p> : <section className="panel space-y-3">
        <p className="text-slate-500">{n + 1} of {c.total}. {c.why}{c.note ? `: ${c.note}` : ""}</p>
        <h2 className="text-xl font-semibold">{c.full_name}</h2><p>{c.title} {c.company}</p>
        {c.phone ? <a href={`tel:${c.phone}`} className="block rounded-lg bg-[var(--navy)] p-3 text-center font-medium text-white">Call {c.phone}</a> : <p>No phone number added.</p>}
        <form key={c.contact_id + c.campaign_id} action={log.bind(null, c.contact_id, c.campaign_id, n)} className="space-y-3">
          <details><summary className="cursor-pointer font-medium">Conversation and next step ({c.campaign})</summary>
            <div className="mt-3 grid gap-3 sm:grid-cols-2">
              {c.history.map((h: any) => <p key={h.occurred_at} className="text-slate-500 sm:col-span-2">{new Date(h.occurred_at).toLocaleDateString("en-IN", { timeZone: "Asia/Kolkata" })}, {h.outcome}{h.summary ? `: ${h.summary}` : ""}{h.feedback ? ` Feedback: ${h.feedback}` : ""}</p>)}
              <label className="text-sm sm:col-span-2">What was said<textarea name="summary" rows={3} className="block w-full rounded-lg border bg-white p-3" /></label>
              <label className="text-sm sm:col-span-2">Feedback<input name="feedback" /></label>
              <label className="text-sm">Next step<input name="next_step" /></label>
              <label className="text-sm">Next step date (IST)<input name="due_at" type="datetime-local" /></label>
            </div>
          </details>
          <p className="font-medium">Log the outcome</p>
          <div className="grid grid-cols-2 gap-2">{Object.keys(outcomes).map((o) => <button key={o} name="outcome" value={o}>{o}</button>)}</div>
        </form>
        <div className="flex justify-between"><Link href="/objections" target="_blank" className="underline">Objection library</Link><Link href={`/today?i=${n + 1}`} className="font-medium underline">Next</Link></div>
      </section>}
    </div>
  );
}
