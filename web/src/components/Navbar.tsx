'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useState } from 'react';
import { Menu, Moon, Sun, X } from 'lucide-react';
import { PRIMARY_NAV, PRIMARY_NAV_LEFT, PRIMARY_NAV_RIGHT } from '@/lib/site';
import { ScrollProgress } from './Motion';
import { useTheme } from './ThemeProvider';

export function Navbar() {
  const pathname = usePathname();
  const { theme, toggle } = useTheme();
  const [open, setOpen] = useState(false);

  return (
    <header className="sticky top-0 z-50 bg-canvas/95 backdrop-blur-sm">
      <nav
        aria-label="Primary navigation"
        className="mx-auto flex h-[84px] max-w-[1280px] items-center justify-between gap-4 px-5 sm:px-10 lg:grid lg:grid-cols-[1fr_auto_1fr] lg:px-20"
      >
        {/* Left desktop pills */}
        <div className="hidden items-center gap-1.5 lg:flex">
          {PRIMARY_NAV_LEFT.map((item) => {
            const active = pathname === item.href;
            return (
              <Link
                key={item.href}
                href={item.href}
                className={active ? 'nav-pill-active' : 'nav-pill'}
              >
                {item.label}
              </Link>
            );
          })}
        </div>

        {/* Center editorial wordmark */}
        <Link
          href="/"
          onClick={() => setOpen(false)}
          className="inline-flex items-center gap-2 font-sans text-[15px] font-bold tracking-[0.18em] text-ink uppercase transition-opacity hover:opacity-75 lg:justify-self-center"
        >
          <span>MobiMind</span>
          <span className="font-mono text-[11px] font-normal tracking-[0.12em] text-ink-muted">
            AI
          </span>
        </Link>

        {/* Right pills + controls */}
        <div className="flex items-center justify-end gap-1.5">
          <div className="hidden items-center gap-1.5 lg:flex">
            {PRIMARY_NAV_RIGHT.map((item) => {
              const active = pathname === item.href;
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  className={active ? 'nav-pill-active' : 'nav-pill'}
                >
                  {item.label}
                </Link>
              );
            })}
            <Link
              href="/download"
              className={
                pathname === '/download' ? 'nav-pill-active' : 'nav-pill'
              }
            >
              Download
            </Link>
          </div>

          <button
            type="button"
            onClick={toggle}
            aria-label={
              theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode'
            }
            className="btn-icon"
          >
            {theme === 'dark' ? (
              <Sun className="h-3.5 w-3.5 transition-transform duration-300 hover:rotate-45" />
            ) : (
              <Moon className="h-3.5 w-3.5 transition-transform duration-300 hover:-rotate-12" />
            )}
          </button>

          <button
            type="button"
            aria-label={open ? 'Close menu' : 'Open menu'}
            aria-expanded={open}
            aria-controls="mobile-nav"
            onClick={() => setOpen((v) => !v)}
            className="btn-icon lg:hidden"
          >
            {open ? (
              <X className="h-3.5 w-3.5" />
            ) : (
              <Menu className="h-3.5 w-3.5" />
            )}
          </button>
        </div>
      </nav>

      <ScrollProgress />

      {/* Mobile drawer */}
      {open && (
        <div
          id="mobile-nav"
          className="hero-enter border-b border-hairline bg-canvas px-5 py-3 sm:px-10 lg:hidden"
          style={{ animationDuration: '240ms' }}
        >
          <div className="flex flex-col divide-y divide-hairline">
            {PRIMARY_NAV.map((item) => {
              const active = pathname === item.href;
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  onClick={() => setOpen(false)}
                  className={`group flex items-center justify-between py-3 text-[15px] ${
                    active
                      ? 'font-semibold text-ink'
                      : 'font-normal text-ink-muted hover:text-ink'
                  }`}
                >
                  <span>{item.label}</span>
                  <span aria-hidden="true" className="arrow-shift font-mono text-[11px] text-ink-muted">
                    →
                  </span>
                </Link>
              );
            })}
            <Link
              href="/support"
              onClick={() => setOpen(false)}
              className="group flex items-center justify-between py-3 text-[15px] text-ink-muted hover:text-ink"
            >
              <span>Support</span>
              <span aria-hidden="true" className="arrow-shift font-mono text-[11px] text-ink-muted">
                →
              </span>
            </Link>
          </div>
        </div>
      )}
    </header>
  );
}
