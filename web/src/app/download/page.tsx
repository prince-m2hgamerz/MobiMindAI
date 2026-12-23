import type { Metadata } from 'next';
import { CheckCircle2, Clock, ShieldCheck, Smartphone } from 'lucide-react';
import { BrandButton, GlassCard, PageHeader, Pill } from '@/components/Glass';
import { APP_ID, APP_VERSION } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Download',
  description:
    'MobiMind AI for Android is coming soon on Google Play. iOS is not available yet. Learn device requirements and how model verification works.',
};

export default function DownloadPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Download"
        title="Coming soon on Google Play"
        description="MobiMind AI v1.0.0 for Android is preparing for Google Play release. We will publish the official Play Store link here once the listing goes live."
      />

      <section className="mx-auto max-w-5xl space-y-6 px-5 sm:px-6">
        <div className="grid gap-4 md:grid-cols-2">
          <GlassCard className="flex flex-col justify-between">
            <div>
              <div className="flex items-center justify-between gap-3">
                <span className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-accent-soft text-accent-strong">
                  <Smartphone className="h-5 w-5" />
                </span>
                <Pill tone="accent">Coming soon on Google Play</Pill>
              </div>
              <h2 className="mt-4 font-serif text-2xl font-semibold text-ink">
                Android
              </h2>
              <p className="mt-2 text-sm leading-6 text-ink-secondary">
                Package ID: <code className="rounded bg-surface-alt px-1.5 py-0.5 font-mono text-xs text-ink">{APP_ID}</code>
                <br />
                Version: <code className="rounded bg-surface-alt px-1.5 py-0.5 font-mono text-xs text-ink">{APP_VERSION}</code>
              </p>
              <ul className="mt-4 space-y-2 text-sm text-ink-secondary">
                <li className="flex items-start gap-2">
                  <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-success" />
                  Android 7.0 (API 24) or newer; targets Android 16 (API 36)
                </li>
                <li className="flex items-start gap-2">
                  <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-success" />
                  <span>
                    64-bit ARM (<code className="font-mono text-xs">arm64-v8a</code>) recommended;{' '}
                    <code className="font-mono text-xs">x86_64</code> supported for emulators
                  </span>
                </li>
                <li className="flex items-start gap-2">
                  <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-success" />
                  16 KB ELF page-size aligned for Android 15/16 devices
                </li>
                <li className="flex items-start gap-2">
                  <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-success" />
                  Model weights downloaded separately over Wi-Fi / HTTPS with SHA-256 verification
                </li>
              </ul>
            </div>
            <div className="mt-6">
              <button
                type="button"
                disabled
                aria-disabled="true"
                className="inline-flex w-full cursor-not-allowed items-center justify-center gap-2 rounded-full border border-border bg-surface-alt px-5 py-2.5 text-sm font-semibold text-ink-secondary"
              >
                <Clock className="h-4 w-4" />
                Google Play link pending release
              </button>
            </div>
          </GlassCard>

          <GlassCard className="flex flex-col justify-between">
            <div>
              <div className="flex items-center justify-between gap-3">
                <span className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-surface-alt text-ink-secondary">
                  <Clock className="h-5 w-5" />
                </span>
                <Pill>Not available yet</Pill>
              </div>
              <h2 className="mt-4 font-serif text-2xl font-semibold text-ink">
                iOS
              </h2>
              <p className="mt-2 text-sm leading-6 text-ink-secondary">
                iOS is <strong className="text-ink">not available yet</strong>. Project
                configuration and Firebase setup files exist in the repository, but the native{' '}
                <code className="rounded bg-surface-alt px-1.5 py-0.5 font-mono text-xs text-ink">llama.cpp</code>{' '}
                library has not been compiled or verified on iOS, and App Store review requirements
                such as Sign in with Apple are not implemented yet.
              </p>
            </div>
            <div className="mt-6">
              <BrandButton href="/device-guide" variant="secondary">
                Check Android RAM requirements
              </BrandButton>
            </div>
          </GlassCard>
        </div>

        <GlassCard className="flex items-start gap-3">
          <ShieldCheck className="mt-0.5 h-5 w-5 shrink-0 text-success" />
          <div className="text-sm leading-6 text-ink-secondary">
            <strong className="text-ink">Only install official builds.</strong> Once released,
            download MobiMind AI only from the verified Google Play listing published by M2H Web
            Solution. Do not install unofficial repackaged APKs.
          </div>
        </GlassCard>
      </section>
    </div>
  );
}
