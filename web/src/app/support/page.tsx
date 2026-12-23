import type { Metadata } from 'next';
import Link from 'next/link';
import { ArrowRight, Mail } from 'lucide-react';
import { PageHeader, RelatedMeta } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
import { APP_ID, PUBLISHER, SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Support & Contact',
  description: `Support for MobiMind AI via ${SUPPORT_EMAIL}.`,
};

export default function SupportPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Support"
        title="Contact"
        description="Direct email—no tracking chat widgets."
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <Reveal>
          <div className="paper-card card-interactive max-w-[780px] p-8">
            <RelatedMeta label="Email" trailing={PUBLISHER} />
            <div className="mt-5 flex flex-col gap-5 sm:flex-row sm:items-center sm:justify-between">
              <div>
                <h2 className="font-sans text-[24px] font-bold text-ink">
                  {SUPPORT_EMAIL}
                </h2>
                <p className="mt-1.5 text-[13px] text-ink-muted">
                  <code className="code-chip">{APP_ID}</code>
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
            <p className="mt-5 border-t border-hairline pt-4 text-[13px] text-ink-muted">
              For bugs, include phone model, Android version, RAM, and model name. Never send passwords.
            </p>
          </div>
        </Reveal>

        <div className="grid gap-8 md:grid-cols-3">
          {[
            { label: '01', title: 'Report reply', body: 'Use the flag icon inside chat.', href: '/safety', cta: 'Safety' },
            { label: '02', title: 'Delete data', body: 'Settings → Account, or email us.', href: '/delete-account', cta: 'Deletion' },
            { label: '03', title: 'Quick answers', body: 'Speed, RAM tiers, and Sign-In fixes.', href: '/faq', cta: 'FAQ' },
          ].map((item, idx) => (
            <Reveal key={item.label} delay={idx * 70}>
              <div className="ruled-hover pt-5">
                <p className="mono-label text-ink-muted">{item.label}</p>
                <h3 className="mt-2 font-sans text-[18px] font-bold text-ink">
                  {item.title}
                </h3>
                <p className="mt-1.5 text-[15px] text-ink-muted">{item.body}</p>
                <Link href={item.href} className="btn-small group mt-5">
                  {item.cta}
                  <ArrowRight className="arrow-shift h-3.5 w-3.5" />
                </Link>
              </div>
            </Reveal>
          ))}
        </div>
      </section>
    </div>
  );
}
