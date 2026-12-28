import { notFound, redirect } from "next/navigation";
import { db } from "@/lib/supabase";
import { resources } from "@/lib/resources";
import { parseCsv, refOptions, workspaceId } from "@/lib/data";

const back = (res: string, m: string): never => redirect(`/${res}?m=${encodeURIComponent(m)}`);

async function save(res: string, form: FormData) {
  "use server";
  const cfg = resources[res], refs = await refOptions(cfg.fields), ws = await workspaceId(), sb = await db();
  const file = form.get("file") as File | null;
  let inputs: Record<string, string>[];
  if (file) {
    if (file.size > 500_000) back(res, "File is too large (500 KB maximum)");
    const [head, ...rows] = parseCsv((await file.text()).replace(/^\uFEFF/, ""));
    inputs = rows.map((r) => Object.fromEntries((head ?? []).map((h, i) => [h.trim(), r[i] ?? ""])));
  } else inputs = [Object.fromEntries(form) as Record<string, string>];
  const errors: string[] = []; let added = 0;
  for (const [n, input] of inputs.entries()) {
    const row: Record<string, unknown> = { workspace_id: ws };
    let problem = "";
    for (const [col, label, type, required] of cfg.fields) {
      let v = String(input[col] ?? input[label] ?? "").trim();
      if (v && type.startsWith("ref:")) {
        const hits = refs[col].filter((o) => o.id === v || o.label.toLowerCase() === v.toLowerCase());
        if (hits.length !== 1) problem = `${label} "${v}" ${hits.length ? "is ambiguous" : "was not found"}`;
        v = hits[0]?.id ?? "";
      }
      if (required && !v) problem ||= `${label} is required`;
      row[col] = !v ? null : type === "datetime-local" ? v + "+05:30" : v;
    }
    if (res === "calls") row.type = "call";
    const error = problem || (await sb.from(cfg.table).insert(row)).error?.message;
    if (error) errors.push(`Row ${n + 1}: ${error}`); else added++;
  }
  back(res, `${added} added. ${errors.length} failed. ${errors.slice(0, 5).join("; ")}`);
}

async function act(res: string, id: string) {
  "use server";
  const { table, done } = resources[res];
  if (!done) return;
  const { data, error } = await (await db()).from(table).update({ [done[1]]: done[2] === "now" ? new Date().toISOString() : done[2] }).eq("id", id).select("id");
  back(res, error?.message ?? (data?.length ? "Updated" : "You don't have permission to do that"));
}

export default async function Page({ params, searchParams }: { params: Promise<{ res: string }>; searchParams: Promise<{ m?: string; q?: string }> }) {
  const { res } = await params, { m, q } = await searchParams;
  if (!Object.hasOwn(resources, res)) notFound();
  const cfg = resources[res], refs = await refOptions(cfg.fields);
  let query = (await db()).from(cfg.table).select("*").limit(200);
  if (cfg.table === "follow_ups") query = query.order("due_at");
  else if (cfg.table === "meetings") query = query.order("starts_at", { ascending: false });
  else if (cfg.table === "activities") query = query.order("occurred_at", { ascending: false });
  else query = query.order("created_at", { ascending: false });
  const { data, error } = await query;
  const show = (row: any, [col, , type]: (typeof cfg.fields)[number]) =>
    type.startsWith("ref:") ? refs[col].find((o) => o.id === row[col])?.label : type === "datetime-local" ? new Date(row[col]).toLocaleString("en-IN", { timeZone: "Asia/Kolkata" }) : row[col];
  const rows = ((data ?? []) as any[]).filter((r) => !q || cfg.fields.map((f) => show(r, f)).join(" ").toLowerCase().includes(q.toLowerCase()));
  return (
    <div className="space-y-5">
      <h1 className="">{cfg.title}</h1>
      {(m || error) && <p role="status" className="text-sm text-orange-800">{m ?? error?.message}</p>}
      <details className="panel"><summary className="cursor-pointer font-medium">Add new</summary>
        <form action={save.bind(null, res)} className="mt-3 grid gap-3 sm:grid-cols-2">
          {cfg.fields.map(([col, label, type, required]) => <label key={col} className="text-sm">{label}
            {type.startsWith("ref:") || type.includes("|") ? <select name={col} required={required} className="block min-h-11 w-full rounded-md border bg-white px-2"><option value="">Select</option>
              {type.includes("|") ? type.split("|").map((o) => <option key={o}>{o}</option>) : refs[col].map((o) => <option key={o.id} value={o.id}>{o.label}</option>)}</select>
              : type === "area" ? <textarea name={col} required={required} rows={6} className="block w-full rounded-lg border bg-white p-3" /> : <input name={col} type={type} required={required} />}</label>)}
          <button className="sm:col-span-2">Save</button>
        </form>
        <form action={save.bind(null, res)} className="mt-4 space-y-2 border-t pt-3">
          <p className="text-sm">Import CSV with these headings: {cfg.fields.map((f) => f[1]).join(", ")}</p>
          <input type="file" name="file" accept=".csv" required /><button>Import</button>
        </form>
      </details>
      <form className="flex gap-2"><input name="q" defaultValue={q} aria-label="Search" placeholder="Search latest 200" /><button>Search</button></form>
      <a className="text-teal-800 underline" href={`/export/${res}`}>Export CSV</a>
      {rows.length ? <div className="panel !p-0"><table className="data">
        <thead><tr>{cfg.fields.map((f) => <th key={f[0]}>{f[1]}</th>)}<th>Status</th></tr></thead>
        <tbody>{rows.map((r) => <tr key={r.id}>
          {cfg.fields.map((f) => <td key={f[0]} data-label={f[1]}>{r[f[0]] == null ? <span className="text-slate-400">Not added</span> : f[0] === "phone" ? <a className="underline" href={`tel:${r.phone}`}>{r.phone}</a> : f[0] === "email" ? <a className="underline" href={`mailto:${r.email}`}>{r.email}</a> : show(r, f)}</td>)}
          <td data-label="Status">{r.completed_at ? "Completed" : r.active === false ? "Lifted" : r.status?.replace("_", " ") ?? (r.active ? <span className="rounded bg-red-50 px-2 py-1 text-red-700">Restricted</span> : "")}
            {cfg.done && !r.completed_at && r.active !== false && r.status !== "completed" && <form action={act.bind(null, res, r.id)}><button className="mt-1">{cfg.done[0]}</button></form>}</td>
        </tr>)}</tbody></table></div> : <p className="panel text-slate-600">{q ? "No matches. Try another search." : "Nothing here yet. Open Add new to create the first record."}</p>}
    </div>
  );
}
