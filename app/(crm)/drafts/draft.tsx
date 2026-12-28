"use client";
import { useState } from "react";
export default function Draft({ to, subject, body }: { to: string; subject: string; body: string }) {
  const [s, setS] = useState(subject), [b, setB] = useState(body);
  return (
    <div className="panel space-y-2">
      <p className="font-medium">{to}</p>
      <input aria-label="Subject" value={s} onChange={(e) => setS(e.target.value)} />
      <textarea aria-label="Body" rows={7} className="w-full rounded-lg border p-3" value={b} onChange={(e) => setB(e.target.value)} />
      <a className="inline-block underline" href={`mailto:${encodeURIComponent(to)}?subject=${encodeURIComponent(s)}&body=${encodeURIComponent(b)}`}>Open in email app</a>
    </div>
  );
}
