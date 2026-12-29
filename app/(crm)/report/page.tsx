import { revalidatePath } from "next/cache";
import { db } from "@/lib/supabase";
async function mark(id: string, form: FormData) {
  "use server";
  await (await db()).from("meetings").update({ status: form.get("status") }).eq("id", id);
  revalidatePath("/", "layout");
}
export default async function Report() {
  const sb = await db(), from = new Date(Date.now() - 7 * 864e5).toISOString(), now = new Date().toISOString();
  const [campaigns, held] = await Promise.all([
    sb.rpc("weekly_report"),
    sb.from("meetings").select("id,title,status").gte("starts_at", from).lte("starts_at", now).in("status", ["scheduled", "confirmed"]).order("starts_at")]);
  const list = (campaigns.data ?? []) as any[];
  const head = ["Campaign", "Client", "Calls", "Connections", "Meetings booked", "No-shows"];
  const rows = list.map((c) => [c.name, c.client_name, c.calls, c.connections, c.booked, c.no_shows]);
  const csv = [head, ...rows].map((r) => r.map((v) => `"${String(v).replace(/^[=+\-@]/, "'$&").replaceAll('"', '""')}"`).join(",")).join("\n");
  return (
    <div className="space-y-4">
      <h1>Weekly client report</h1><p>Last 7 days. Each client should receive only their own row.</p>
      <div className="panel overflow-x-auto !p-0"><table className="w-full text-left"><thead><tr>{head.map((h) => <th key={h} className="p-3">{h}</th>)}</tr></thead>
        <tbody>{rows.map((r, i) => <tr key={i} className="border-t">{r.map((v, j) => <td key={j} className="p-3">{v}</td>)}</tr>)}</tbody></table></div>
      {list.map((c, i) => <a key={c.id} className="block underline" download={`${c.name}-weekly.csv`} href={"data:text/csv;charset=utf-8," + encodeURIComponent(csv.split("\n").filter((_, j) => j === 0 || j === i + 1).join("\n"))}>Download report for {c.name}</a>)}
      {(held.data ?? []).map((x) => <form key={x.id} action={mark.bind(null, x.id)} className="panel flex flex-wrap items-center gap-2"><span className="flex-1">{x.title}: did it happen?</span><button name="status" value="completed">Completed</button><button name="status" value="no_show">No-show</button></form>)}
    </div>
  );
}
