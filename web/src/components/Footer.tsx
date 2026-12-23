import Image from 'next/image';
import Link from 'next/link';
import {
  APP_ID,
  FOOTER_LEGAL,
  FOOTER_PRODUCT,
  FOOTER_RESOURCES,
  PUBLISHER,
  SUPPORT_EMAIL,
} from '@/lib/site';

export function Footer() {
  return (
    <footer className="mt-20 border-t border-border bg-glass-fill/60">
      <div className="mx-auto max-w-6xl px-4 py-12 sm:px-6">
        <div className="grid gap-8 sm:grid-cols-2 lg:grid-cols-4">
          <div>
            <Link href="/" className="inline-flex items-center gap-2.5 font-serif text-lg font-semibold text-ink">
              <Image
                src="/brand/icon-512.png"
                alt="MobiMind AI"
                width={32}
                height={32}
                className="h-8 w-8 rounded-[10px]"
              />
              MobiMind AI
            </Link>
            <p className="mt-3 text-sm leading-6 text-ink-secondary">
              Download your AI once. Chat anywhere. On-device inference powered by
              llama.cpp with no cloud AI fallback.
            </p>
            <p className="mt-3 text-xs leading-5 text-ink-tertiary">
              Chats run on your device. Optional cloud sync and content reports use
              Firebase; synced chats are encrypted in transit and at rest, not
              end-to-end encrypted.
            </p>
          </div>

          <div>
            <h2 className="text-sm font-semibold text-ink">Product</h2>
            <ul className="mt-3 space-y-2.5 text-sm">
              {FOOTER_PRODUCT.map((item) => (
                <li key={item.href}>
                  <Link href={item.href} className="text-ink-secondary transition hover:text-accent-strong">
                    {item.label}
                  </Link>
                </li>
              ))}
            </ul>
          </div>

          <div>
            <h2 className="text-sm font-semibold text-ink">Resources</h2>
            <ul className="mt-3 space-y-2.5 text-sm">
              {FOOTER_RESOURCES.map((item) => (
                <li key={item.href}>
                  <Link href={item.href} className="text-ink-secondary transition hover:text-accent-strong">
                    {item.label}
                  </Link>
                </li>
              ))}
              <li>
                <a
                  href={`mailto:${SUPPORT_EMAIL}`}
                  className="text-ink-secondary transition hover:text-accent-strong"
                >
                  {SUPPORT_EMAIL}
                </a>
              </li>
            </ul>
          </div>

          <div>
            <h2 className="text-sm font-semibold text-ink">Privacy & Legal</h2>
            <ul className="mt-3 space-y-2.5 text-sm">
              {FOOTER_LEGAL.map((item) => (
                <li key={item.href}>
                  <Link href={item.href} className="text-ink-secondary transition hover:text-accent-strong">
                    {item.label}
                  </Link>
                </li>
              ))}
            </ul>
          </div>
        </div>

        <div className="mt-10 flex flex-col gap-2 border-t border-border pt-6 text-xs text-ink-tertiary sm:flex-row sm:items-center sm:justify-between">
          <p>
            © 2026 {PUBLISHER} · MobiMind AI (<span className="font-mono">{APP_ID}</span>)
          </p>
          <p>
            Android release in preparation · iOS not available yet. Model names belong to their respective owners.
          </p>
        </div>
      </div>
    </footer>
  );
}
