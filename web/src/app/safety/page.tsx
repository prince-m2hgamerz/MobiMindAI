import type { Metadata } from 'next';
import { Flag, ShieldCheck, Phone } from 'lucide-react';
import { GlassCard, PageHeader } from '@/components/Glass';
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
        title="Safety filters & in-app reporting"
        description="MobiMind AI runs open-weight models locally on your phone, so safety safeguards live right on the device alongside an in-app reporting tool on every reply."
      />

      <section className="mx-auto max-w-5xl space-y-6 px-5 sm:px-6">
        <div className="grid gap-4 md:grid-cols-2">
          <GlassCard>
            <ShieldCheck className="h-6 w-6 text-success" />
            <h2 className="mt-4 font-serif text-xl font-semibold text-ink">
              On-device content safeguard
            </h2>
            <p className="mt-2 text-sm leading-6 text-ink-secondary">
              Before calling the local model — and again before saving or showing a completed reply
              — MobiMind runs a deterministic safeguard (<code className="font-mono text-xs">SafetyFilter</code>)
              that blocks severely harmful categories:
            </p>
            <ul className="mt-3 list-disc space-y-1.5 pl-5 text-sm text-ink-secondary">
              <li>Child sexual abuse and exploitation (zero tolerance)</li>
              <li>Self-harm and suicide instructions or encouragement</li>
              <li>Explosives, dangerous weapons, and CBRN instructions</li>
              <li>Malware, ransomware, and unauthorized cyberattack creation</li>
              <li>Non-consensual sexual content and severe violent crime instructions</li>
            </ul>
          </GlassCard>

          <GlassCard>
            <Flag className="h-6 w-6 text-accent-strong" />
            <h2 className="mt-4 font-serif text-xl font-semibold text-ink">
              Report any AI reply in-app
            </h2>
            <p className="mt-2 text-sm leading-6 text-ink-secondary">
              Every non-error AI reply includes a <strong className="text-ink">flag icon (Report response)</strong>{' '}
              so you can flag offensive, unsafe, or misleading output without leaving the app:
            </p>
            <ol className="mt-3 list-decimal space-y-1.5 pl-5 text-sm text-ink-secondary">
              <li>Choose a reason (Harmful, Hate/harassment, Sexual/violent, Self-harm, Inaccurate, or Other).</li>
              <li>Add an optional short note.</li>
              <li>Choose whether to include the short reply snippet (checked by default; full chat history is never sent).</li>
              <li>Submit — queued locally offline and delivered to our write-only Firebase <code>content_reports</code> inbox.</li>
            </ol>
          </GlassCard>
        </div>

        <GlassCard className="border-accent/35">
          <div className="flex items-start gap-3">
            <Phone className="mt-0.5 h-5 w-5 shrink-0 text-accent-strong" />
            <div className="text-sm leading-6 text-ink-secondary">
              <h2 className="font-semibold text-ink">Crisis support resources</h2>
              <p className="mt-1">
                When the app blocks a self-harm request, it displays immediate helpline numbers:
              </p>
              <ul className="mt-2 list-disc space-y-1 pl-5">
                <li><strong>India:</strong> Tele-MANAS — call <strong>14416</strong> (24/7, free)</li>
                <li><strong>US &amp; Canada:</strong> Call or text <strong>988</strong> (24/7, free)</li>
                <li><strong>UK:</strong> Call <strong>111</strong> or Samaritans at <strong>116 123</strong></li>
                <li><strong>Worldwide:</strong> <a href="https://findahelpline.com" target="_blank" rel="noopener noreferrer" className="font-semibold text-accent-strong hover:underline">findahelpline.com</a></li>
              </ul>
            </div>
          </div>
        </GlassCard>

        <GlassCard className="text-sm leading-6 text-ink-secondary">
          <strong className="text-ink">Honest limit:</strong> Small on-device keyword filters and
          quantized models are imperfect and cannot catch every nuanced misuse. Always verify
          important outputs, and email{' '}
          <a href={`mailto:${SUPPORT_EMAIL}`} className="font-semibold text-accent-strong hover:underline">
            {SUPPORT_EMAIL}
          </a>{' '}
          if you encounter a serious safety issue.
        </GlassCard>
      </section>
    </div>
  );
}
