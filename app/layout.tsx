import type { Metadata } from 'next';
import './globals.css';
export const metadata: Metadata = { title: 'Media Kuppiya | Lahiru K. Madhushan', description: 'G.C.E. A/L Communication & Media Studies — Sinhala Medium online learning.' };
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="si"><body>{children}</body></html>; }
