"use client";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useState } from "react";
import { LayoutDashboard, Sun, Users, Kanban, Menu, X } from "lucide-react";
const main = [["Home","/dashboard",LayoutDashboard],["My day","/today",Sun],["Contacts","/contacts",Users],["Pipeline","/pipeline",Kanban]] as const;
const more = [["Campaigns","/campaigns"],["Companies","/companies"],["Calls","/calls"],["Follow-ups","/follow-ups"],["Meetings","/meetings"],["DNC","/dnc"],["Templates","/templates"],["Email drafts","/drafts"],["Call analysis","/analyse"],["Objections","/objections"],["Alerts and health","/insights"],["Weekly report","/report"]];
export default function Nav({ signOut }: { signOut: () => Promise<void> }) {
  const path = usePathname();
  const [open, setOpen] = useState(false);
  useEffect(() => setOpen(false), [path]);
  const toggle = <button onClick={() => setOpen(!open)} aria-expanded={open} className="flex items-center justify-center gap-2 !bg-transparent !px-3">{open ? <X size={18} /> : <Menu size={18} />}More</button>;
  return (
    <>
      <div className="sticky top-0 z-30 rounded-t-[2rem] bg-[var(--navy)] text-white max-md:rounded-none">
        <nav aria-label="Main" className="flex items-center gap-2 px-6 py-3">
          <Link href="/dashboard" className="mr-auto flex items-center gap-2 text-xl font-bold"><img src="/icon.svg" alt="" width={32} height={32} />gtm desk</Link>
          <div className="hidden items-center gap-1 md:flex">
            {main.map(([label, href, Icon]) => <Link key={href} href={href} className={`flex min-h-11 items-center gap-2 rounded-full px-4 ${path === href ? "bg-[var(--lime)] font-semibold text-black" : "text-slate-300 hover:bg-white/10"}`}><Icon size={16} aria-hidden />{label}</Link>)}
            {toggle}
          </div>
          <form action={signOut}><button className="!bg-white/10">Sign out</button></form>
        </nav>
        {open && <div className="grid max-h-[60vh] grid-cols-2 gap-2 overflow-y-auto p-4 md:grid-cols-4">{more.map(([l, h]) => <Link key={h} href={h} className="flex min-h-11 items-center rounded-2xl bg-white/10 px-4">{l}</Link>)}</div>}
      </div>
      <nav aria-label="Quick" className="fixed inset-x-3 bottom-[max(.75rem,env(safe-area-inset-bottom))] z-40 grid grid-cols-5 rounded-full bg-[var(--navy)] p-1 text-xs text-white md:hidden">
        {main.map(([label, href, Icon]) => <Link key={href} href={href} className={`flex min-h-12 flex-col items-center justify-center rounded-full ${path === href ? "bg-[var(--lime)] text-black" : ""}`}><Icon size={18} aria-hidden />{label}</Link>)}
        {toggle}
      </nav>
    </>
  );
}
