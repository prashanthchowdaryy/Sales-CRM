import { redirect } from "next/navigation";
import { db } from "@/lib/supabase";
import Content from "./content";
import Nav from "./nav";
async function signOut() { "use server"; await (await db()).auth.signOut(); redirect("/login"); }
export default function Shell({ children }: { children: React.ReactNode }) {
  return (
    <div className="mx-auto max-w-7xl md:p-4">
      <Nav signOut={signOut} />
      <main className="min-h-screen bg-[#fbfbfd] p-4 pb-28 md:rounded-b-[2rem] md:p-8"><Content>{children}</Content></main>
    </div>
  );
}
