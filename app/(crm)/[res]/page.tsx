import { revalidatePath } from "next/cache";
import { notFound, redirect } from "next/navigation";
import { db } from "@/lib/supabase";
import { nameCol, resources } from "@/lib/resources";
import { parseCsv, refName, refOptions, withNames, workspaceId } from "@/lib/data";
import RefSelect from "../ref-select";

export const maxDuration = 60; // room for a long import
const back = (res: string, m: string): never => redirect(`/${res}?m=${encodeURIComponent(m)}`);

// Saves in batches. If a batch is refused it is split in half until the bad rows are found.
async function insertAll(table: string, rows: { n: number; row: Record<string, unknown> }[], errors: string[]): Promise<number> {
  if (!rows.length) return 0;
  const { error } = await (await db()).from(table).insert(rows.map((r) => r.row));
  if (!error) return rows.length;
  if (rows.length === 1) { errors.push(`Row ${rows[0].n}: ${error.message}`); return 0; }
  const mid = rows.length >> 1;
  return (await insertAll(table, rows.slice(0, mid), errors)) + (await insertAll(table, rows.slice(mid), errors));
}

async function save(res: string, form: FormData) {
  "use server";
  const cfg = resources[res];
  if (!cfg) return;
  const ws = await workspaceId();
  const file = form.get("file") as File | null;
  let inputs: Record<string, string>[];
  if (file) {
    if (file.size > 500_000) back(res, "File is too large (500 KB maximum)");
    const [head, ...rows] = parseCsv((await file.text()).replace(/^\uFEFF/, ""));
    inputs = rows.map((r) => Object.fromEntries((head ?? []).map((h, i) => [h.trim(), r[i] ?? ""])));
  } else inputs = [Object.fromEntries(form) as Record<string, string>];
  if (file && res === "contacts") {
    const rows = inputs.map((r) => ({ full_name: r.full_name ?? r.Name, company: r.Company, title: r.title ?? r["Job title"], email: r.email ?? r.Email, phone: r.phone ?? r.Phone, campaign: r.Campaign }));
    const sb = await db(), total = { added: 0, linked: 0, errors: [] as string[] };
    for (let i = 0; i < rows.length; i += 500) { // in parts, so a long sheet never hits the database time limit
      const { data, error } = await sb.rpc("import_contacts", { p_workspace: ws, p_rows: rows.slice(i, i + 500) });
      if (error) { total.errors.push(`Rows ${i + 1} to ${Math.min(i + 500, rows.length)}: ${error.message}`); continue; }
      total.added += data.added; total.linked += data.linked;
      for (const e of data.errors) total.errors.push(`Row ${i + e.n}: ${e.message}`);
    }
    revalidatePath("/", "layout");
    back(res, `${total.added} added. ${total.linked ? `${total.linked} already saved, now in the campaign. ` : ""}${total.errors.length} failed. ${total.errors.slice(0, 5).join("; ")}`);
  }
  const refs = file ? await refOptions(cfg.fields) : {};
  const errors: string[] = [], good: { n: number; row: Record<string, unknown> }[] = [];
  for (const [n, input] of inputs.entries()) {
    const row: Record<string, unknown> = { workspace_id: ws };
    let problem = "";
    for (const [col, label, type, required] of cfg.fields) {
      let v = String(input[col] ?? input[label] ?? "").trim();
      if (v && file && type.startsWith("ref:")) {
        const hits = refs[col].filter((o) => o.id === v || o.label.toLowerCase() === v.toLowerCase());
        if (hits.length !== 1) problem = `${label} "${v}" ${hits.length ? "is ambiguous" : "was not found"}`;
        v = hits[0]?.id ?? "";
      }
      if (required && !v) problem ||= `${label} is required`;
      row[col] = !v ? null : type === "datetime-local" ? v + "+05:30" : v;
    }
    if (res === "calls") row.type = "call";
    if (problem) errors.push(`Row ${n + 1}: ${problem}`); else good.push({ n: n + 1, row });
  }
  let added = 0;
  for (let i = 0; i < good.length; i += 500) added += await insertAll(cfg.table, good.slice(i, i + 500), errors);
  revalidatePath("/", "layout");
  back(res, `${added} added. ${errors.length} failed. ${errors.slice(0, 5).join("; ")}`);
}

async function act(res: string, id: string) {
  "use server";
  const { table, done } = resources[res];
  if (!done) return;
  const { data, error } = await (await db()).from(table).update({ [done[1]]: done[2] === "now" ? new Date().toISOString() : done[2] }).eq("id", id).select("id");
  revalidatePath("/", "layout");
  back(res, error?.message ?? (data?.length ? "Updated" : "You don't have permission to do that"));
}

export default async function Page({ params, searchParams }: { params: Promise<{ res: string }>; searchParams: Promise<{ m?: string; q?: string }> }) {
  const { res } = await params, { m, q } = await searchParams;
  if (!Object.hasOwn(resources, res)) notFound();
  const cfg = resources[res], sb = await db();
  let query = sb.from(cfg.table).select(withNames(cfg.fields)).limit(200);
  if (res === "calls") query = query.eq("type", "call");
  const term = (q ?? "").replace(/[,()"\\*%:]/g, " ").trim();
  if (term) {
    // search every record, including by campaign, company or contact name
    const parts = cfg.fields.filter((f) => ["text", "area"].includes(f[2]) || f[2].includes("|")).map((f) => `${f[0]}.ilike."*${term}*"`);
    await Promise.all(cfg.fields.filter((f) => f[2].startsWith("ref:")).map(async ([col, , type]) => {
      const t = type.slice(4), { data } = await sb.from(t).select("id").ilike(nameCol[t], `%${term}%`).limit(100);
      if (data?.length) parts.push(`${col}.in.(${data.map((d) => d.id).join(",")})`);
    }));
    query = query.or(parts.join(","));
  }
  if (cfg.table === "follow_ups") query = query.order("due_at");
  else if (cfg.table === "meetings") query = query.order("starts_at", { ascending: false });
  else if (cfg.table === "activities") query = query.order("occurred_at", { ascending: false });
  else query = query.order("created_at", { ascending: false });
  const { data, error } = await query;
  const show = (row: any, [col, , type]: (typeof cfg.fields)[number]) =>
    type.startsWith("ref:") ? refName(row, type) : type === "datetime-local" ? new Date(row[col]).toLocaleString("en-IN", { timeZone: "Asia/Kolkata" }) : row[col];
  const rows = (data ?? []) as any[];
  return (
    <div className="space-y-5">
      <h1 className="">{cfg.title}</h1>
      {(m || error) && <p role="status" className="text-sm text-orange-800">{m ?? error?.message}</p>}
      <details className="panel"><summary className="cursor-pointer font-medium">Add new</summary>
        <form action={save.bind(null, res)} className="mt-3 grid gap-3 sm:grid-cols-2">
          {cfg.fields.map(([col, label, type, required]) => <label key={col} className="text-sm">{label}
            {type.startsWith("ref:") ? <RefSelect name={col} table={type.slice(4)} placeholder="Select" required={required} className="block min-h-11 w-full rounded-md border bg-white px-2" />
              : type.includes("|") ? <select name={col} required={required} className="block min-h-11 w-full rounded-md border bg-white px-2"><option value="">Select</option>{type.split("|").map((o) => <option key={o}>{o}</option>)}</select>
              : type === "area" ? <textarea name={col} required={required} rows={6} className="block w-full rounded-lg border bg-white p-3" /> : <input name={col} type={type} required={required} />}</label>)}
          <button className="sm:col-span-2">Save</button>
        </form>
        <form action={save.bind(null, res)} className="mt-4 space-y-2 border-t pt-3">
          <p className="text-sm">Import CSV with these headings: {cfg.fields.map((f) => f[1]).join(", ")}{res === "contacts" && ". Add a Campaign column to put them straight into a campaign"}</p>
          <input type="file" name="file" accept=".csv" required /><button>Import</button>
        </form>
      </details>
      <form className="flex gap-2"><input name="q" defaultValue={q} aria-label="Search" placeholder="Search" /><button>Search</button></form>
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
