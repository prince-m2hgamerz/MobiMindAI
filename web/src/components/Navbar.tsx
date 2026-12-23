'use client';

import Image from 'next/image';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useState } from 'react';
import { Menu, Moon, Sun, X } from 'lucide-react';
import { APP_NAME, PRIMARY_NAV } from '@/lib/site';
import { useTheme } from './ThemeProvider';

export function Navbar() {
  const pathname = usePathname();
  const { theme, toggle } = useTheme();
  const [open, setOpen] = useState(false);

  return (
    <header className="fixed inset-x-0 top-0 z-50 px-4 pt-3 sm:px-6">
      <nav
        aria-label="Primary navigation"
        className="liquid-glass mx-auto flex h-14 max-w-6xl items-center justify-between rounded-full px-3 sm:px-4"
      >
        <Link
          href="/"
          className="flex items-center gap-2.5 rounded-full pr-2 font-serif text-lg font-semibold tracking-tight text-ink focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent-strong"
          onClick={() => setOpen(false)}
        >
          <Image
            src="/brand/icon-512.png"
            alt="MobiMind AI logo"
            width={32}
            height={32}
            className="h-8 w-8 rounded-[10px]"
            priority
          />
          <span>
            MobiMind <span className="font-sans text-xs font-bold tracking-wider text-accent-strong">AI</span>
          </span>
        </Link>

        <div className="hidden items-center gap-1 md:flex">
          {PRIMARY_NAV.filter((item) => item.href !== '/download').map((item) => {
            const active = pathname === item.href;
            return (
              <Link
                key={item.href}
                href={item.href}
                className={`rounded-full px-3.5 py-1.5 text-sm font-medium transition focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent-strong ${
                  active
                    ? 'bg-accent-soft text-accent-strong'
                    : 'text-ink-secondary hover:bg-surface-alt/70 hover:text-ink'
                }`}
              >
                {item.label}
              </Link>
            );
          })}
        </div>

        <div className="flex items-center gap-1.5">
          <button
            type="button"
            onClick={toggle}
            aria-label={theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode'}
            className="inline-flex h-9 w-9 items-center justify-center rounded-full border border-border bg-surface/60 text-ink transition hover:bg-surface-alt focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent-strong"
          >
            {theme === 'dark' ? <Sun className="h-4 w-4" /> : <Moon className="h-4 w-4" />}
          </button>

          <Link
            href="/download"
            className="hidden rounded-full bg-accent-strong px-4 py-1.5 text-sm font-semibold text-white transition hover:opacity-92 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent-strong sm:inline-flex"
          >
            Download
          </Link>

          <button
            type="button"
            aria-label={open ? 'Close menu' : 'Open menu'}
            aria-expanded={open}
            aria-controls="mobile-nav"
            onClick={() => setOpen((v) => !v)}
            className="inline-flex h-9 w-9 items-center justify-center rounded-full border border-border bg-surface/60 text-ink transition hover:bg-surface-alt focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent-strong md:hidden"
          >
            {open ? <X className="h-4 w-4" /> : <Menu className="h-4 w-4" />}
          </button>
        </div>
      </nav>

      {open && (
        <div
          id="mobile-nav"
          className="liquid-glass mx-auto mt-2 max-w-6xl rounded-3xl p-3 md:hidden"
        >
          <div className="flex flex-col gap-1">
            {PRIMARY_NAV.map((item) => {
              const active = pathname === item.href;
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  onClick={() => setOpen(false)}
                  className={`rounded-2xl px-4 py-2.5 text-sm font-medium transition ${
                    active
                      ? 'bg-accent-soft text-accent-strong'
                      : 'text-ink hover:bg-surface-alt/70'
                  }`}
                >
                  {item.label}
                </Link>
              );
            })}
            <Link
              href="/support"
              onClick={() => setOpen(false)}
              className="rounded-2xl px-4 py-2.5 text-sm font-medium text-ink-secondary hover:bg-surface-alt/70"
            >
              Support ({APP_NAME})
            </Link>
          </div>
        </div>
      )}
    </header>
  );
}
