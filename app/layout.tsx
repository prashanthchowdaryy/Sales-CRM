import "./globals.css";
import { Plus_Jakarta_Sans } from "next/font/google";
const inter = Plus_Jakarta_Sans({ subsets: ["latin"], variable: "--font-app" });
export const metadata = { title: "GTM Desk", description: "Your Entire GTM Workflow. One Workspace." };
export const viewport = { width: "device-width", initialScale: 1, viewportFit: "cover" };
export default function Root({ children }: { children: React.ReactNode }) {
  return <html lang="en" className={inter.variable}><body>{children}</body></html>;
}
