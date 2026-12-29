import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { db } from "@/lib/supabase";

async function create(form: FormData) {
  "use server";
  const sb = await db();
  const text = (k: string) => String(form.get(k) ?? "").trim();
  const { data: m } = await sb.from("workspace_members").select("workspace_id").limit(1).single();
  const { error } = !text("name") || !text("client_name") ? { error: { message: "Name and client are required" } } :
    await sb.from("campaigns").insert({ workspace_id: m?.workspace_id, name: text("name"), client_name: text("client_name"), product: text("product"), geography: text("geography"),
      icp: { industries: text("industries"), employees: text("employees"), titles: text("titles") } });
  if (error) redirect("/campaigns?m=" + encodeURIComponent(error.message));
  revalidatePath("/", "layout");
  redirect("/campaigns");
}
const fields = [["name", "Campaign name"], ["client_name", "Client"], ["product", "Product or service"], ["geography", "Target geography"], ["industries", "Target industries"], ["employees", "Employee range"], ["titles", "Buyer job titles"]];

export default async function Campaigns({ searchParams }: { searchParams: Promise<{ m?: string }> }) {
  const { m } = await searchParams;
  const { data, error } = await (await db()).from("campaigns").select("*").order("created_at", { ascending: false });
  return (
    <div className="max-w-3xl space-y-6">
      <h1 className="text-xl font-semibold">Campaigns</h1>
      {(m || error) && <p role="alert" className="text-red-700">{m ?? error?.message}</p>}
      <ul className="space-y-2">
        {data?.map((c) => <li key={c.id} className="rounded-lg border bg-white p-4"><strong>{c.name}</strong><p className="text-sm text-slate-600">{c.client_name}, {c.status}</p></li>)}
        {!data?.length && <li className="text-slate-600">No campaigns yet. Add your first one below.</li>}
      </ul>
      <form action={create} className="grid gap-3 sm:grid-cols-2">
        {fields.map(([k, l]) => <label key={k} className="text-sm">{l}<input name={k} required={k === "name" || k === "client_name"} /></label>)}
        <button className="sm:col-span-2">Add campaign</button>
      </form>
    </div>
  );
}
