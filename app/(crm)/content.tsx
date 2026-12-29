"use client";
import { usePathname } from "next/navigation";
import { useEffect, useState } from "react";
import Skeleton from "./skeleton";
// Shows the loading skeleton while moving to another screen.
// Do not turn this back into loading.tsx: with that file, Next.js 15 can leave the page blank after a form is saved.
export default function Content({ children }: { children: React.ReactNode }) {
  const path = usePathname();
  const [leaving, setLeaving] = useState("");
  useEffect(() => {
    let wait: ReturnType<typeof setTimeout>, stop: ReturnType<typeof setTimeout>;
    const click = (e: MouseEvent) => {
      const a = (e.target as Element).closest?.("a");
      if (!a || e.button || e.metaKey || e.ctrlKey || e.shiftKey || a.target || a.hasAttribute("download") || a.origin !== location.origin || a.pathname === location.pathname || a.pathname.startsWith("/export")) return;
      clearTimeout(wait); clearTimeout(stop);
      wait = setTimeout(() => setLeaving(location.pathname), 120); // fast screens skip the skeleton
      stop = setTimeout(() => setLeaving(""), 10000);
    };
    document.addEventListener("click", click);
    return () => { document.removeEventListener("click", click); clearTimeout(wait); clearTimeout(stop); };
  }, [path]);
  const busy = leaving === path;
  return <>{busy && <Skeleton />}<div hidden={busy}>{children}</div></>;
}
