import type { Metadata, Viewport } from 'next';
import { Inter, JetBrains_Mono, Lora } from 'next/font/google';
import { AmbientBackdrop } from '@/components/Glass';
import { Footer } from '@/components/Footer';
import { Navbar } from '@/components/Navbar';
import { ThemeProvider } from '@/components/ThemeProvider';
import { APP_NAME, SITE_URL } from '@/lib/site';
import './globals.css';

const inter = Inter({
  subsets: ['latin'],
  variable: '--font-inter',
  display: 'swap',
});

const lora = Lora({
  subsets: ['latin'],
  variable: '--font-lora',
  display: 'swap',
});

const jetbrainsMono = JetBrains_Mono({
  subsets: ['latin'],
  variable: '--font-jetbrains-mono',
  display: 'swap',
});

export const viewport: Viewport = {
  themeColor: [
    { media: '(prefers-color-scheme: light)', color: '#f2f2f7' },
    { media: '(prefers-color-scheme: dark)', color: '#060608' },
  ],
};

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: `${APP_NAME} — Offline AI Chat on Your Phone`,
    template: `%s | ${APP_NAME}`,
  },
  description:
    'Download open-weight GGUF AI models once and chat offline on Android using llama.cpp. No ads, no trackers, no cloud AI fallback. Optional encrypted-in-transit Firebase sync.',
  alternates: {
    canonical: '/',
  },
  openGraph: {
    type: 'website',
    siteName: APP_NAME,
    url: SITE_URL,
    title: `${APP_NAME} — Offline AI Chat on Your Phone`,
    description:
      'Run 39 verified open-weight GGUF models locally on Android with SHA-256 verified downloads and Liquid Glass UI.',
  },
  twitter: {
    card: 'summary_large_image',
    title: `${APP_NAME} — Offline AI Chat on Your Phone`,
    description:
      'Download your AI once. Chat anywhere. On-device inference powered by llama.cpp.',
  },
};

const themeScript = `
(function(){
  try {
    var saved = localStorage.getItem('mobimind-theme');
    var dark = saved ? saved === 'dark' : window.matchMedia('(prefers-color-scheme: dark)').matches;
    if (dark) document.documentElement.classList.add('dark');
  } catch (e) {}
})();
`;

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="en"
      suppressHydrationWarning
      className={`${inter.variable} ${lora.variable} ${jetbrainsMono.variable}`}
    >
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeScript }} />
      </head>
      <body className="antialiased">
        <a href="#main-content" className="skip-link">
          Skip to content
        </a>
        <ThemeProvider>
          <AmbientBackdrop />
          <Navbar />
          <main id="main-content" className="min-h-[70vh]">
            {children}
          </main>
          <Footer />
        </ThemeProvider>
      </body>
    </html>
  );
}
