import type { Metadata } from 'next';
import './style.css';
export const metadata: Metadata = { title: 'TriLedger | Settlement Operations', description: 'Institutional asset settlement and consortium governance' };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="en"><body>{children}</body></html>; }
