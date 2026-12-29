import { db } from "./supabase";
import { nameCol, type Field } from "./resources";
export async function workspaceId() {
  const { data } = await (await db()).from("workspace_members").select("workspace_id").limit(1).single();
  return data?.workspace_id as string;
}
export async function refOptions(fields: Field[]) {
  const sb = await db();
  const out: Record<string, { id: string; label: string }[]> = {};
  await Promise.all(fields.filter((f) => f[2].startsWith("ref:")).map(async ([col, , type]) => {
    const t = type.slice(4);
    const { data } = await sb.from(t).select(`id,label:${nameCol[t]}`).order(nameCol[t]).limit(1000);
    out[col] = (data ?? []) as unknown as { id: string; label: string }[];
  }));
  return out;
}
export function parseCsv(s: string) {
  const rows: string[][] = [[""]]; let quoted = false;
  for (let i = 0; i < s.length; i++) {
    const c = s[i], row = rows[rows.length - 1];
    if (quoted) { if (c === '"' && s[i + 1] === '"') { row[row.length - 1] += '"'; i++; } else if (c === '"') quoted = false; else row[row.length - 1] += c; }
    else if (c === '"') quoted = true; else if (c === ",") row.push(""); else if (c === "\n") rows.push([""]); else if (c !== "\r") row[row.length - 1] += c;
  }
  return rows.filter((r) => r.some(Boolean));
}
