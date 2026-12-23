import type { Metadata } from 'next';
import { PageHeader, RelatedMeta } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
import { SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'AI Safety & Content Reporting',
  description:
    'On-device content safeguards and in-app response reporting in MobiMind AI.',
};

export default function SafetyPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="AI safety"
        title="Safety & Reporting"
        statementLead="On-device safeguards."
        statementRest="Plus a report button on every AI reply."
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <div className="grid gap-6 lg:grid-cols-2">
          <Reveal className="h-full">
            <article className="paper-card card-interactive h-full p-8">
              <RelatedMeta label="Filter" trailing="LOCAL" />
              <h2 className="mt-5 font-sans text-[21px] font-bold text-ink">
                Blocked categories
              </h2>
              <ul className="mt-4 list-disc space-y-1.5 pl-5 text-[15px] text-ink-muted">
                <li>Child sexual abuse and exploitation</li>
                <li>Self-harm and suicide instructions</li>
                <li>Explosives, weapons, and CBRN</li>
                <li>Malware and cyberattacks</li>
                <li>Non-consensual sexual or violent crime content</li>
              </ul>
            </article>
          </Reveal>

          <Reveal delay={90} className="h-full">
            <article className="paper-card card-interactive h-full p-8">
              <RelatedMeta label="Report" trailing="IN-APP" />
              <h2 className="mt-5 font-sans text-[21px] font-bold text-ink">
                Flag any AI reply
              </h2>
              <ol className="mt-4 list-decimal space-y-1.5 pl-5 text-[15px] text-ink-muted">
                <li>Tap the flag icon below a reply.</li>
                <li>Pick a reason and optional note.</li>
                <li>Choose whether to attach the short snippet.</li>
                <li>Submit to our write-only <code className="code-chip">content_reports</code> inbox.</li>
              </ol>
            </article>
          </Reveal>
        </div>

        <Reveal>
          <section className="max-w-[740px]">
            <p className="mono-label text-ink-muted">Crisis helplines</p>
            <ul className="mt-3 divide-y divide-hairline border-t border-b border-hairline text-[15px]">
              {[
                ['India', 'Tele-MANAS · 14416 (24/7)'],
                ['US & Canada', '988 (24/7)'],
                ['UK', '111 or Samaritans 116 123'],
              ].map(([region, detail]) => (
                <li key={region} className="grid gap-1 py-3 sm:grid-cols-3">
                  <span className="font-semibold text-ink">{region}</span>
                  <span className="text-ink-muted sm:col-span-2">{detail}</span>
                </li>
              ))}
              <li className="grid gap-1 py-3 sm:grid-cols-3">
                <span className="font-semibold text-ink">Worldwide</span>
                <a
                  href="https://findahelpline.com"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="font-medium text-ink underline underline-offset-4 hover:opacity-75 sm:col-span-2"
                >
                  findahelpline.com
                </a>
              </li>
            </ul>
            <p className="mt-5 text-[13px] text-ink-muted">
              Small on-device filters are imperfect. Report serious issues to{' '}
              <a
                href={`mailto:${SUPPORT_EMAIL}`}
                className="font-medium text-ink underline underline-offset-4 hover:opacity-75"
              >
                {SUPPORT_EMAIL}
              </a>
              .
            </p>
          </section>
        </Reveal>
      </section>
    </div>
  );
}
