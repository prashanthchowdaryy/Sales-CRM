import { revalidatePath } from "next/cache";
import { db } from "@/lib/supabase";
async function verify(id: string) {
  "use server";
  await (await db()).from("contacts").update({ verified_at: new Date().toISOString(), email_status: "verified" }).eq("id", id);
  revalidatePath("/insights");
}
export default async function Insights() {
  const sb = await db(), ago = (d: number) => Date.now() - d * 864e5;
  const [contacts, interested, acts] = await Promise.all([
    sb.from("contacts").select("*").is("deleted_at", null),
    sb.from("contact_campaigns").select("contact_id,campaign_id").eq("stage", "interested"),
    sb.from("activities").select("contact_id,campaign_id").gte("occurred_at", new Date(ago(7)).toISOString())]);
  const active = new Set((acts.data ?? []).map((a) => a.contact_id + a.campaign_id));
  const stale = (interested.data ?? []).filter((r) => !active.has(r.contact_id + r.campaign_id));
  const name = (id: string) => contacts.data?.find((c) => c.id === id)?.full_name;
  const issues = (contacts.data ?? []).map((c) => ({ c, list: [!c.phone && "No phone", !c.email ? "No email" : c.email_status !== "verified" && "Email unverified", (!c.verified_at || Date.parse(c.verified_at) < ago(90)) && "Not checked in 90 days"].filter(Boolean) })).filter((x) => x.list.length);
  return (
    <div className="max-w-2xl space-y-4">
      <h1>Alerts and health</h1>
      <section className="panel"><h2 className="font-semibold">Stale interested leads ({stale.length})</h2>{stale.map((r) => <p key={r.contact_id + r.campaign_id}>{name(r.contact_id)}: no activity for 7 days</p>)}</section>
      <h2 className="font-semibold">Data to fix ({issues.length})</h2>
      {issues.map(({ c, list }) => <div key={c.id} className="panel"><p className="font-medium">{c.full_name}</p><p>{list.join(", ")}</p>
        {c.email && <form action={verify.bind(null, c.id)}><button className="mt-2">I checked these details</button></form>}</div>)}
    </div>
  );
}
