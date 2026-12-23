import type { Metadata } from 'next';
import Link from 'next/link';
import { ArrowRight, Mail } from 'lucide-react';
import { PageHeader, RelatedMeta } from '@/components/Glass';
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
        description="Have a bug report, model question, privacy inquiry, or deletion request? Reach us directly by email—we do not run third-party tracking chat widgets."
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <div className="paper-card max-w-[820px] p-8">
          <RelatedMeta label="Direct email" trailing={PUBLISHER} />
          <div className="mt-6 flex flex-col gap-5 sm:flex-row sm:items-center sm:justify-between">
            <div>
              <h2 className="font-sans text-[26px] font-bold leading-[31px] text-ink">
                {SUPPORT_EMAIL}
              </h2>
              <p className="mt-2 text-[14px] text-ink-muted">
                App ID: <code className="code-chip">{APP_ID}</code>
              </p>
            </div>
            <a
              href={`mailto:${SUPPORT_EMAIL}?subject=MobiMind%20AI%20Support`}
              className="btn-primary shrink-0"
            >
              <Mail className="h-4 w-4" />
              Send email
            </a>
          </div>
          <p className="mt-6 border-t border-hairline pt-5 font-serif text-[17px] leading-[25.5px] text-ink-muted">
            When reporting a bug, helpful details include your phone model,
            Android version, RAM amount, the model name/variant you used, and
            what happened. Please do{' '}
            <strong className="font-semibold text-ink">not</strong> send
            passwords or private chats you do not want to share.
          </p>
        </div>

        <div className="grid gap-8 md:grid-cols-3">
          {[
            {
              label: '01 · Safety',
              title: 'Report an AI response',
              body: 'Use the flag button beneath any AI reply inside the app for the fastest safety report.',
              href: '/safety',
              cta: 'AI safety & reporting',
            },
            {
              label: '02 · Privacy',
              title: 'Delete account or data',
              body: 'Delete immediately inside Settings → Account, or email us with your sign-in address.',
              href: '/delete-account',
              cta: 'Account deletion page',
            },
            {
              label: '03 · Help',
              title: 'Troubleshooting',
              body: 'Check answers on slow inference, RAM tiers, downloads, and Google Sign-In errors.',
              href: '/faq',
              cta: 'Read FAQ',
            },
          ].map((item) => (
            <div key={item.label} className="border-t border-hairline pt-5">
              <p className="mono-label text-ink-muted">{item.label}</p>
              <h3 className="mt-2 font-sans text-[18px] font-bold text-ink">
                {item.title}
              </h3>
              <p className="mt-2 text-[15px] leading-[22px] text-ink-muted">
                {item.body}
              </p>
              <Link
                href={item.href}
                className="btn-small mt-5"
              >
                {item.cta}
                <ArrowRight className="h-3.5 w-3.5" />
              </Link>
            </div>
          ))}
        </div>
      </section>
    </div>
  );
}
