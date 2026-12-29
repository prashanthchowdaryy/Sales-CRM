import { revalidatePath } from "next/cache";
import { db } from "@/lib/supabase";
async function verify(id: string) {
  "use server";
  await (await db()).from("contacts").update({ verified_at: new Date().toISOString(), email_status: "verified" }).eq("id", id);
  revalidatePath("/", "layout");
}
export default async function Insights() {
  const sb = await db(), ago = (d: number) => Date.now() - d * 864e5;
  const [{ data: found, count }, { data: old }] = await Promise.all([
    sb.from("contacts").select("*", { count: "exact" }).is("deleted_at", null)
      .or(`phone.is.null,phone.eq.,email.is.null,email.eq.,email_status.neq.verified,verified_at.is.null,verified_at.lt.${new Date(ago(90)).toISOString()}`).order("created_at").order("id").limit(50),
    sb.rpc("stale_interested")]);
  const stale = (old ?? []) as any[];
  const issues = (found ?? []).map((c) => ({ c, list: [!c.phone && "No phone", !c.email ? "No email" : c.email_status !== "verified" && "Email unverified", (!c.verified_at || Date.parse(c.verified_at) < ago(90)) && "Not checked in 90 days"].filter(Boolean) }));
  return (
    <div className="max-w-2xl space-y-4">
      <h1>Alerts and health</h1>
      <section className="panel"><h2 className="font-semibold">Stale interested leads ({stale.length})</h2>{stale.map((r) => <p key={r.contact_id + r.campaign_id}>{r.full_name}: no activity for 7 days</p>)}</section>
      <h2 className="font-semibold">Data to fix ({count ?? 0})</h2>{(count ?? 0) > 50 && <p className="text-slate-500">Showing the first 50</p>}
      {issues.map(({ c, list }) => <div key={c.id} className="panel"><p className="font-medium">{c.full_name}</p><p>{list.join(", ")}</p>
        {c.email && <form action={verify.bind(null, c.id)}><button className="mt-2">I checked these details</button></form>}</div>)}
    </div>
  );
}
