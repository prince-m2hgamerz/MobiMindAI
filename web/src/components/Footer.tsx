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
    <footer className="mt-20 bg-[#141413] text-[#87867f]">
      <div className="mx-auto max-w-[1280px] px-5 py-14 sm:px-10 lg:px-20 lg:py-16">
        <div className="grid gap-10 lg:grid-cols-12 lg:gap-16">
          <div className="flex flex-col justify-between gap-8 lg:col-span-5">
            <div>
              <Link
                href="/"
                className="inline-flex items-center gap-2 font-sans text-[15px] font-bold tracking-[0.18em] text-[#faf9f5] uppercase transition-opacity hover:opacity-75"
              >
                <span>MobiMind</span>
                <span className="font-mono text-[11px] font-normal tracking-[0.12em] text-[#b0aea5]">
                  AI
                </span>
              </Link>
              <p className="mt-5 max-w-xs text-[13px] leading-[20px] text-[#87867f]">
                On-device AI chat powered by llama.cpp. Optional Firebase sync
                is not end-to-end encrypted.
              </p>
            </div>

            <div className="space-y-1">
              <p className="font-mono text-[11px] uppercase tracking-[0.06em] text-[#b0aea5]">
                {PUBLISHER} · {APP_ID}
              </p>
              <p className="text-[11px] text-[#87867f]">
                © 2026 {PUBLISHER} · iOS not available yet.
              </p>
            </div>
          </div>

          <div className="lg:col-span-7">
            <div className="border-b border-[#3d3d3a]">
              {FOOTER_GROUPS.map((group, idx) => (
                <details
                  key={group.title}
                  open={idx === 0}
                  className="ruled-hover-dark group"
                >
                  <summary className="flex h-[52px] cursor-pointer list-none items-center justify-between text-[16px] font-normal text-[#faf9f5] transition-colors hover:text-[#b0aea5]">
                    <span>{group.title}</span>
                    <ChevronDown className="h-4 w-4 shrink-0 text-[#87867f] transition-transform duration-300 group-open:rotate-180" />
                  </summary>
                  <ul className="accordion-panel grid gap-2 pb-5 sm:grid-cols-2">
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
                            className="text-[13px] text-[#87867f] transition-colors hover:text-[#faf9f5]"
                          >
                            {item.label}
                          </a>
                        ) : (
                          <Link
                            href={item.href}
                            className="text-[13px] text-[#87867f] transition-colors hover:text-[#faf9f5]"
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

            <div className="mt-6 flex flex-wrap items-center justify-between gap-4 text-[13px]">
              <a
                href={`mailto:${SUPPORT_EMAIL}`}
                className="text-[#b0aea5] transition-colors hover:text-[#faf9f5]"
              >
                {SUPPORT_EMAIL}
              </a>
              <span className="mono-label text-[#87867f]">
                Google Play pending
              </span>
            </div>
          </div>
        </div>
      </div>
    </footer>
  );
}
