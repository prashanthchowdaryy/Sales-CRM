"use client";
import { useEffect, useRef, useState } from "react";
// The same dropdown as before. Its list loads only when the form is open, so pages with thousands of contacts stay fast.
export default function RefSelect({ name, table, placeholder, required, className }: { name: string; table: string; placeholder: string; required?: boolean; className?: string }) {
  const el = useRef<HTMLSelectElement>(null);
  const [options, setOptions] = useState<{ id: string; label: string }[]>([]);
  const [state, setState] = useState("Loading");
  useEffect(() => {
    let live = true;
    const load = () => fetch(`/options/${table}`).then((r) => (r.ok ? r.json() : Promise.reject())).then((d) => { if (live) { setOptions(d); setState(""); } }).catch(() => { if (live) setState("Could not load. Reload the page."); });
    const box = el.current?.closest("details");
    if (!box || box.open) { load(); return () => { live = false; }; }
    const open = () => { if (box.open) { box.removeEventListener("toggle", open); load(); } };
    box.addEventListener("toggle", open);
    return () => { live = false; box.removeEventListener("toggle", open); };
  }, [table]);
  return <select ref={el} name={name} aria-label={placeholder === "Select" ? undefined : placeholder} required={required} className={className}><option value="">{state || placeholder}</option>{options.map((o) => <option key={o.id} value={o.id}>{o.label}</option>)}</select>;
}
