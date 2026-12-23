import Link from 'next/link';
import { ChevronDown } from 'lucide-react';
import {
  APP_ID,
  FOOTER_LEGAL,
  FOOTER_PRODUCT,
  FOOTER_RESOURCES,
  GITHUB_RELEASE_PAGE,
  GITHUB_REPO_URL,
  PUBLISHER,
  SUPPORT_EMAIL,
} from '@/lib/site';

const FOOTER_GROUPS = [
  {
    title: 'Product',
    links: FOOTER_PRODUCT.map((item) => ({
      href: item.href,
      label: item.label,
      external: false,
    })),
  },
  {
    title: 'Resources',
    links: [
      ...FOOTER_RESOURCES.map((item) => ({
        href: item.href,
        label: item.label,
        external: false,
      })),
      {
        href: `mailto:${SUPPORT_EMAIL}`,
        label: SUPPORT_EMAIL,
        external: true,
      },
    ],
  },
  {
    title: 'Terms and policies',
    links: FOOTER_LEGAL.map((item) => ({
      href: item.href,
      label: item.label,
      external: false,
    })),
  },
  {
    title: 'Releases & source',
    links: [
      { href: '/download', label: 'Android APK (v1.0.0)', external: false },
      { href: GITHUB_RELEASE_PAGE, label: 'GitHub release v1.0.0', external: true },
      { href: GITHUB_REPO_URL, label: 'GitHub repository', external: true },
    ],
  },
];

export function Footer() {
  return (
    <footer className="mt-24 bg-[#141413] text-[#87867f]">
      <div className="mx-auto max-w-[1280px] px-5 py-16 sm:px-10 lg:px-20 lg:py-20">
        <div className="grid gap-12 lg:grid-cols-12 lg:gap-16">
          {/* Brand & honest disclosure */}
          <div className="flex flex-col justify-between gap-10 lg:col-span-5">
            <div>
              <Link
                href="/"
                className="inline-flex items-center gap-2 font-sans text-[15px] font-bold tracking-[0.18em] text-[#faf9f5] uppercase"
              >
                <span>MobiMind</span>
                <span className="font-mono text-[11px] font-normal tracking-[0.12em] text-[#b0aea5]">
                  AI
                </span>
              </Link>
              <h2 className="mt-8 text-[13px] font-semibold text-[#faf9f5]">
                Our mission
              </h2>
              <p className="mt-2 max-w-sm text-[13px] leading-[20px] text-[#87867f]">
                Download open-weight language models once and run them privately
                on everyday Android hardware with llama.cpp, SHA-256 checksum
                verification, and honest memory estimates.
              </p>
              <p className="mt-4 max-w-sm text-[13px] leading-[20px] text-[#87867f]">
                Chats run on your device. Optional cloud sync and content reports
                use Firebase; synced chats are encrypted in transit and at rest,
                not end-to-end encrypted.
              </p>
            </div>

            <div className="space-y-1.5">
              <p className="font-mono text-[11px] uppercase tracking-[0.06em] text-[#b0aea5]">
                {PUBLISHER} · {APP_ID}
              </p>
              <p className="text-[11px] leading-[16.5px] tracking-[0.02em] text-[#87867f]">
                © 2026 {PUBLISHER}. Android APK available via GitHub Releases;
                Google Play listing pending. iOS not available yet.
              </p>
            </div>
          </div>

          {/* Ruled accordion rows (even on desktop, per design spec) */}
          <div className="lg:col-span-7">
            <div className="border-b border-[#3d3d3a]">
              {FOOTER_GROUPS.map((group, idx) => (
                <details
                  key={group.title}
                  open={idx === 0}
                  className="group border-t border-[#3d3d3a]"
                >
                  <summary className="flex h-[52px] cursor-pointer list-none items-center justify-between text-[17px] font-normal text-[#faf9f5] transition-colors hover:text-[#b0aea5]">
                    <span>{group.title}</span>
                    <ChevronDown className="h-4 w-4 shrink-0 text-[#87867f] transition-transform group-open:rotate-180" />
                  </summary>
                  <ul className="grid gap-2 pb-6 sm:grid-cols-2">
                    {group.links.map((item) => (
                      <li key={item.label}>
                        {item.external ? (
                          <a
                            href={item.href}
                            target={item.href.startsWith('http') ? '_blank' : undefined}
                            rel={
                              item.href.startsWith('http')
                                ? 'noopener noreferrer'
                                : undefined
                            }
                            className="text-[13px] leading-[20px] tracking-[0.01em] text-[#87867f] transition-colors hover:text-[#faf9f5]"
                          >
                            {item.label}
                          </a>
                        ) : (
                          <Link
                            href={item.href}
                            className="text-[13px] leading-[20px] tracking-[0.01em] text-[#87867f] transition-colors hover:text-[#faf9f5]"
                          >
                            {item.label}
                          </Link>
                        )}
                      </li>
                    ))}
                  </ul>
                </details>
              ))}
            </div>

            <div className="mt-8 flex flex-wrap items-center justify-between gap-4 text-[13px]">
              <a
                href={`mailto:${SUPPORT_EMAIL}`}
                className="text-[#b0aea5] transition-colors hover:text-[#faf9f5]"
              >
                {SUPPORT_EMAIL}
              </a>
              <span className="mono-label text-[#87867f]">
                Model names belong to their respective owners
              </span>
            </div>
          </div>
        </div>
      </div>
    </footer>
  );
}
