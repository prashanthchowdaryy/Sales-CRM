import { cache } from "react";
import { db } from "./supabase";
import { nameCol, type Field } from "./resources";
export const workspaceId = cache(async () => {
  const { data } = await (await db()).from("workspace_members").select("workspace_id").limit(1).single();
  return data?.workspace_id as string;
});
export type Option = { id: string; label: string };
// Supabase returns at most 1000 rows per request, so read page by page.
export async function allOptions(table: string) {
  const sb = await db(), col = nameCol[table], out: Option[] = [], company = table === "contacts" ? ",companies(name)" : "";
  for (let from = 0; ; from += 1000) {
    const { data, error } = await sb.from(table).select(`id,label:${col}${company}`).order(col).order("id").range(from, from + 999);
    if (error) throw new Error(error.message);
    out.push(...(data as unknown as Option[]));
    if (data.length < 1000) break;
  }
  if (!company) return out;
  // Two people with the same name: show the company so the right one gets picked.
  const seen = new Map<string, number>();
  for (const o of out) seen.set(o.label, (seen.get(o.label) ?? 0) + 1);
  return (out as (Option & { companies?: { name: string } })[]).map(({ id, label, companies }) => ({ id, label: seen.get(label)! > 1 && companies ? `${label}, ${companies.name}` : label }));
}
export async function refOptions(fields: Field[]) {
  const out: Record<string, Option[]> = {};
  await Promise.all(fields.filter((f) => f[2].startsWith("ref:")).map(async ([col, , type]) => { out[col] = await allOptions(type.slice(4)); }));
  return out;
}
// "*, campaigns(name), contacts(full_name)" so each row arrives with the names it shows
export const withNames = (fields: Field[]) => ["*", ...fields.filter((f) => f[2].startsWith("ref:")).map((f) => `${f[2].slice(4)}(${nameCol[f[2].slice(4)]})`)].join(",");
export const refName = (row: any, type: string): string | undefined => row[type.slice(4)]?.[nameCol[type.slice(4)]];
export function parseCsv(s: string) {
  const rows: string[][] = [[""]]; let quoted = false;
  for (let i = 0; i < s.length; i++) {
    const c = s[i], row = rows[rows.length - 1];
    if (quoted) { if (c === '"' && s[i + 1] === '"') { row[row.length - 1] += '"'; i++; } else if (c === '"') quoted = false; else row[row.length - 1] += c; }
    else if (c === '"') quoted = true; else if (c === ",") row.push(""); else if (c === "\n") rows.push([""]); else if (c !== "\r") row[row.length - 1] += c;
  }
  return rows.filter((r) => r.some(Boolean));
}
