import Link from "next/link";
import { db } from "@/lib/supabase";

export default async function Dashboard() {
  const sb = await db();
  const ist = (t: number) => new Date(t).toLocaleDateString("en-CA", { timeZone: "Asia/Kolkata" });
  const [{ data: auth }, { data: h, error }] = await Promise.all([sb.auth.getClaims(), sb.rpc("home_stats")]);
  const days = [6, 5, 4, 3, 2, 1, 0].map((n) => {
    const t = Date.now() - n * 864e5;
    return { label: new Date(t).toLocaleDateString("en-IN", { weekday: "short", timeZone: "Asia/Kolkata" }), n: Number(h?.calls[ist(t)] ?? 0) };
  });
  const max = Math.max(1, ...days.map((d) => d.n));
  const stats = [["Active campaigns", h?.campaigns, "--butter", "/campaigns"], ["Companies", h?.companies, "--lilac", "/companies"], ["Contacts", h?.contacts, "--sky", "/contacts"], ["Upcoming meetings", h?.meetings, "--pink", "/meetings"]] as const;
  return (
    <div className="space-y-6">
      <div><h1>Hello, {(auth?.claims.email as string | undefined)?.split("@")[0]}!</h1><p className="text-slate-500">What do you want to close today?</p>{error && <p role="alert" className="text-red-700">{error.message}</p>}</div>
      <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        {stats.map(([label, value, colour, href]) => <Link key={label} href={href} className="panel" style={{ background: `var(${colour})` }}><p className="text-3xl font-bold">{value ?? "?"}</p><p>{label}</p></Link>)}
      </div>
      <section className="panel flex flex-wrap items-center justify-between gap-4 !bg-[var(--lime)]">
        <div><h2>Your call queue</h2><p>{h?.due_count ?? 0} follow-ups due now</p></div>
        <Link href="/today" className="rounded-full bg-black px-6 py-3 font-semibold text-white">Start calling</Link>
      </section>
      <div className="grid gap-4 lg:grid-cols-2">
        <section className="panel"><h2>Calls, last 7 days</h2>
          <div className="mt-4 flex h-44 items-end gap-3">{days.map((d) => <div key={d.label} className="flex h-full flex-1 flex-col items-center justify-end gap-1"><span>{d.n}</span><div className="w-full rounded-full bg-[#7c5cf0]" style={{ height: `${(d.n / max) * 70}%`, minHeight: 6 }} /><span className="text-slate-500">{d.label}</span></div>)}</div>
        </section>
        <section className="panel space-y-2"><h2>Due follow-ups</h2>
          {(h?.due as any[])?.map((f) => <Link key={f.id} href="/today" className="flex justify-between gap-3 rounded-2xl bg-[var(--mint)] p-3"><span className="font-semibold">{f.full_name}</span><span>{new Date(f.due_at).toLocaleDateString("en-IN", { timeZone: "Asia/Kolkata" })}</span></Link>)}
          {!h?.due.length && <p className="text-slate-500">Nothing due. Well done.</p>}
        </section>
      </div>
    </div>
  );
}
