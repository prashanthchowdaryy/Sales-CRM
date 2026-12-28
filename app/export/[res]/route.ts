import { db } from "@/lib/supabase";
import { resources } from "@/lib/resources";
import { refOptions } from "@/lib/data";
export async function GET(_: Request, { params }: { params: Promise<{ res: string }> }) {
  const { res } = await params;
  if (!Object.hasOwn(resources, res)) return new Response("Not found", { status: 404 });
  const { table, fields } = resources[res], refs = await refOptions(fields), sb = await db();
  const cell = (v: unknown) => { let s = String(v ?? ""); if (/^[=+\-@\t\r]/.test(s)) s = "'" + s; return `"${s.replaceAll('"', '""')}"`; };
  const lines = [fields.map((f) => cell(f[1])).join(",")];
  for (let from = 0; ; from += 1000) {
    const { data, error } = await sb.from(table).select("*").order("id").range(from, from + 999);
    if (error) return new Response(error.message, { status: 500 });
    for (const r of data as any[]) lines.push(fields.map(([c]) => cell(refs[c]?.find((o) => o.id === r[c])?.label ?? r[c])).join(","));
    if (data.length < 1000) break;
  }
  return new Response("\uFEFF" + lines.join("\n"), { headers: { "content-type": "text/csv; charset=utf-8", "content-disposition": `attachment; filename="${res}.csv"` } });
}
