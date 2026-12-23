import type { Metadata } from 'next';
import Link from 'next/link';
import { Flag, Mail, ShieldAlert, Trash2 } from 'lucide-react';
import { GlassCard, PageHeader } from '@/components/Glass';
import { APP_ID, PUBLISHER, SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Support & Contact',
  description:
    'Get help with MobiMind AI, report bugs, ask privacy questions, or request account deletion via help@m2hwebsolution.in.',
};

export default function SupportPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Support"
        title="Contact M2H Web Solution"
        description="Have a bug report, model question, privacy inquiry, or deletion request? Reach us directly by email — we do not run tracking chat widgets."
      />

      <section className="mx-auto max-w-5xl space-y-6 px-5 sm:px-6">
        <GlassCard className="p-6 sm:p-8">
          <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
            <div className="flex items-start gap-4">
              <span className="inline-flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-accent-soft text-accent-strong">
                <Mail className="h-6 w-6" />
              </span>
              <div>
                <h2 className="font-serif text-2xl font-semibold text-ink">
                  Email support
                </h2>
                <p className="mt-1 text-sm text-ink-secondary">
                  Publisher: {PUBLISHER} · App ID:{' '}
                  <code className="rounded bg-surface-alt px-1.5 py-0.5 font-mono text-xs text-ink">
                    {APP_ID}
                  </code>
                </p>
              </div>
            </div>
            <a
              href={`mailto:${SUPPORT_EMAIL}?subject=MobiMind%20AI%20Support`}
              className="inline-flex items-center justify-center gap-2 rounded-full bg-accent-strong px-5 py-2.5 text-sm font-semibold text-white transition hover:opacity-92"
            >
              <Mail className="h-4 w-4" />
              {SUPPORT_EMAIL}
            </a>
          </div>
          <p className="mt-5 text-sm leading-6 text-ink-secondary">
            When reporting a bug, helpful details include your phone model, Android version, RAM
            amount, the model name/variant you used, and what happened. Please do{' '}
            <strong className="text-ink">not</strong> send passwords or private chats you do not
            want to share.
          </p>
        </GlassCard>

        <div className="grid gap-4 md:grid-cols-3">
          <GlassCard>
            <Flag className="h-5 w-5 text-accent-strong" />
            <h3 className="mt-3 text-base font-semibold text-ink">Report an AI response</h3>
            <p className="mt-1.5 text-sm leading-6 text-ink-secondary">
              Use the flag button beneath any AI reply inside the app for the fastest safety report.
            </p>
            <Link href="/safety" className="mt-3 inline-block text-sm font-semibold text-accent-strong hover:underline">
              AI safety &amp; reporting →
            </Link>
          </GlassCard>

          <GlassCard>
            <Trash2 className="h-5 w-5 text-accent-strong" />
            <h3 className="mt-3 text-base font-semibold text-ink">Delete account or data</h3>
            <p className="mt-1.5 text-sm leading-6 text-ink-secondary">
              Delete immediately inside Settings → Account, or email us with your sign-in address.
            </p>
            <Link href="/delete-account" className="mt-3 inline-block text-sm font-semibold text-accent-strong hover:underline">
              Account deletion page →
            </Link>
          </GlassCard>

          <GlassCard>
            <ShieldAlert className="h-5 w-5 text-accent-strong" />
            <h3 className="mt-3 text-base font-semibold text-ink">Troubleshooting</h3>
            <p className="mt-1.5 text-sm leading-6 text-ink-secondary">
              Check answers on slow inference, RAM tiers, downloads, and Google Sign-In errors.
            </p>
            <Link href="/faq" className="mt-3 inline-block text-sm font-semibold text-accent-strong hover:underline">
              Read FAQ →
            </Link>
          </GlassCard>
        </div>
      </section>
    </div>
  );
}
