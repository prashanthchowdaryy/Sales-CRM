import { createServerClient, type CookieOptions } from "@supabase/ssr";
import { NextResponse, type NextRequest } from "next/server";
export async function middleware(req: NextRequest) {
  let res = NextResponse.next({ request: req });
  const sb = createServerClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!, {
    cookies: {
      getAll: () => req.cookies.getAll(),
      setAll: (list: { name: string; value: string; options: CookieOptions }[]) => {
        list.forEach((c) => req.cookies.set(c.name, c.value));
        res = NextResponse.next({ request: req });
        list.forEach((c) => res.cookies.set(c.name, c.value, c.options));
      },
    },
  });
  const { data } = await sb.auth.getClaims();
  const user = data?.claims;
  if (!user && req.nextUrl.pathname !== "/login") return NextResponse.redirect(new URL("/login", req.url));
  return res;
}
export const config = { matcher: [{ source: "/((?!_next|favicon.ico|icon.svg).*)", missing: [{ type: "header", key: "next-router-prefetch" }] }] };
