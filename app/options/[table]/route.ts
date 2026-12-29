import { allOptions } from "@/lib/data";
const tables = ["campaigns", "companies", "contacts"];
export async function GET(_: Request, { params }: { params: Promise<{ table: string }> }) {
  const { table } = await params;
  if (!tables.includes(table)) return new Response("Not found", { status: 404 });
  try { return Response.json(await allOptions(table), { headers: { "cache-control": "private, no-store" } }); }
  catch { return new Response("Could not load the list", { status: 500 }); }
}
