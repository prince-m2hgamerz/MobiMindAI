import type { Metadata } from 'next';
import { PageHeader, RelatedMeta } from '@/components/Glass';
import { SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'AI Safety & Content Reporting',
  description:
    'Learn how MobiMind AI screens severely harmful prompts/outputs on-device and how to report offensive AI replies directly inside the app.',
};

export default function SafetyPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="AI safety"
        title="Safety & Reporting"
        statementLead="Safeguards on device."
        statementRest="Because open-weight models run locally, restricted-content filtering and response reporting live inside the app itself."
        description="Every non-error AI reply includes a flag button so you can report harmful, unsafe, or misleading output without leaving the chat."
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <div className="grid gap-6 lg:grid-cols-2">
          <article className="paper-card p-8">
            <RelatedMeta label="Safeguard" trailing="LOCAL" />
            <h2 className="mt-5 font-sans text-[21px] font-bold text-ink">
              On-device content filter
            </h2>
            <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
              Before calling the local model—and again before saving or showing
              a completed reply—MobiMind runs a deterministic safeguard (
              <code className="code-chip">SafetyFilter</code>) that blocks
              severely harmful categories:
            </p>
            <ul className="mt-4 list-disc space-y-1.5 pl-5 text-[15px] leading-[22px] text-ink-muted">
              <li>Child sexual abuse and exploitation (zero tolerance)</li>
              <li>Self-harm and suicide instructions or encouragement</li>
              <li>Explosives, dangerous weapons, and CBRN instructions</li>
              <li>Malware, ransomware, and unauthorized cyberattack creation</li>
              <li>Non-consensual sexual content and severe violent crime instructions</li>
            </ul>
          </article>

          <article className="paper-card p-8">
            <RelatedMeta label="Reporting" trailing="IN-APP" />
            <h2 className="mt-5 font-sans text-[21px] font-bold text-ink">
              Report any AI reply
            </h2>
            <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
              Tap the <strong className="font-semibold text-ink">flag icon (Report response)</strong>{' '}
              beneath any AI reply to flag offensive, unsafe, or misleading
              output without leaving the app:
            </p>
            <ol className="mt-4 list-decimal space-y-1.5 pl-5 text-[15px] leading-[22px] text-ink-muted">
              <li>Choose a reason (Harmful, Hate/harassment, Sexual/violent, Self-harm, Inaccurate, or Other).</li>
              <li>Add an optional short note.</li>
              <li>Choose whether to include the short reply snippet (checked by default; full chat history is never sent).</li>
              <li>Submit — queued locally offline and delivered to our write-only Firebase <code className="code-chip">content_reports</code> inbox.</li>
            </ol>
          </article>
        </div>

        <section className="max-w-[740px] border-t border-hairline pt-8">
          <p className="mono-label text-ink-muted">Crisis support</p>
          <h2 className="mt-2 font-sans text-[21px] font-bold text-ink">
            Immediate helpline resources
          </h2>
          <p className="mt-2 font-serif text-[17px] leading-[25.5px] text-ink-muted">
            When the app blocks a self-harm request, it surfaces immediate,
            free support numbers:
          </p>
          <ul className="mt-4 divide-y divide-hairline border-t border-b border-hairline text-[15px]">
            {[
              ['India', 'Tele-MANAS — call 14416 (24/7, free)'],
              ['US & Canada', 'Call or text 988 (24/7, free)'],
              ['United Kingdom', 'Call 111 or Samaritans at 116 123'],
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
        </section>

        <p className="max-w-[740px] border-t border-hairline pt-6 text-[15px] leading-[22px] text-ink-muted">
          <strong className="font-semibold text-ink">Honest limit:</strong> Small
          on-device keyword filters and quantized models are imperfect and
          cannot catch every nuanced misuse. Always verify important outputs,
          and email{' '}
          <a
            href={`mailto:${SUPPORT_EMAIL}`}
            className="font-medium text-ink underline underline-offset-4 hover:opacity-75"
          >
            {SUPPORT_EMAIL}
          </a>{' '}
          if you encounter a serious safety issue.
        </p>
      </section>
    </div>
  );
}
