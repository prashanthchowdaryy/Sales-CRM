import { redirect } from "next/navigation";
import { db } from "@/lib/supabase";

async function auth(form: FormData) {
  "use server";
  const sb = await db();
  const creds = { email: String(form.get("email")), password: String(form.get("password")) };
  const signup = form.get("mode") === "signup";
  const { data, error } = signup ? await sb.auth.signUp(creds) : await sb.auth.signInWithPassword(creds);
  if (error) redirect("/login?m=" + encodeURIComponent(error.message));
  if (!data.session) redirect("/login?m=Check your email to confirm, then sign in.");
  redirect("/dashboard");
}

export default async function Login({ searchParams }: { searchParams: Promise<{ m?: string }> }) {
  const { m } = await searchParams;
  return (
    <main className="panel mx-auto mt-16 max-w-sm space-y-4 !p-6">
      <img src="/icon.svg" alt="" width={56} height={56} /><h1>GTM Desk</h1><p className="text-slate-500">Your entire GTM workflow in one workspace.</p>
      {m && <p role="alert" className="text-sm text-orange-700">{m}</p>}
      <form action={auth} className="space-y-3">
        <label className="block text-sm">Email<input name="email" type="email" required /></label>
        <label className="block text-sm">Password<input name="password" type="password" minLength={8} required /></label>
        <button name="mode" value="signin" className="w-full">Sign in</button>
        <button name="mode" value="signup" className="w-full !bg-slate-700">Create account</button>
      </form>
    </main>
  );
}
