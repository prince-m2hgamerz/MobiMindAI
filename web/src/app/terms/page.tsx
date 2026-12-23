import type { Metadata } from 'next';
import Link from 'next/link';
import { GlassCard, PageHeader, Pill } from '@/components/Glass';
import { APP_ID, EFFECTIVE_DATE, PUBLISHER, SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Terms of Use (Draft)',
  description:
    'Draft Terms of Use for MobiMind AI prepared for publisher review prior to Google Play launch.',
};

export default function TermsPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Draft for owner review"
        title="Terms of Use"
        description={`Draft terms for MobiMind AI (${APP_ID}), published by ${PUBLISHER}. Please have qualified legal counsel review before finalizing for production launch.`}
      />

      <article className="mx-auto max-w-4xl space-y-5 px-5 sm:px-6">
        <GlassCard className="border-warning/40 bg-warning-soft/50">
          <Pill tone="warning">Draft — not legal advice</Pill>
          <p className="mt-3 text-sm leading-6 text-ink">
            This document is a starting draft prepared for review by {PUBLISHER} before publishing
            MobiMind AI on Google Play (effective date placeholder: {EFFECTIVE_DATE}).
          </p>
        </GlassCard>

        {[
          {
            title: '1. Using MobiMind AI',
            text: `MobiMind AI lets you download open-weight GGUF language models and run them locally on your device. By using the app, you agree to comply with these terms, applicable laws, and the individual license terms of each model you download.`,
          },
          {
            title: '2. Acceptable use & prohibited content',
            text: `You may not use MobiMind AI to generate, seek, or distribute illegal or severely harmful material, including child sexual abuse or exploitation material, self-harm or suicide instructions, weapons/explosives/CBRN instructions, malware or cyberattack tools, or non-consensual sexual/violent content. MobiMind includes on-device safeguards and in-app reporting tools.`,
          },
          {
            title: '3. AI output disclaimer',
            text: `Outputs are generated probabilistically by small on-device open-weight models and may be inaccurate, incomplete, biased, or offensive. Do not rely on MobiMind AI for medical, legal, financial, or emergency advice. Verify important information independently.`,
          },
          {
            title: '4. Third-party models & licenses',
            text: `Model weights are not bundled inside the app and are downloaded directly from Hugging Face repositories under their publishers’ licenses (such as Apache-2.0, Gemma Terms of Use, and Llama 3.2 Community License). You are responsible for reviewing and complying with those licenses.`,
          },
          {
            title: '5. Optional account & cloud sync',
            text: `Accounts and cloud sync are optional. If you create an account, keep your credentials secure and do not misuse the service or spam the content reporting inbox. You may delete your account anytime inside the app or via the deletion page.`,
          },
          {
            title: '6. Availability & warranty disclaimer',
            text: `MobiMind AI is provided “as is” without warranties of any kind to the fullest extent permitted by law. Performance depends on your device hardware, thermal limits, and available memory.`,
          },
          {
            title: '7. Contact',
            text: `Questions regarding these draft terms may be directed to ${PUBLISHER} at ${SUPPORT_EMAIL}.`,
          },
        ].map((section) => (
          <GlassCard key={section.title}>
            <h2 className="font-serif text-xl font-semibold text-ink">{section.title}</h2>
            <p className="mt-3 text-sm leading-6 text-ink-secondary">{section.text}</p>
          </GlassCard>
        ))}

        <p className="text-center text-xs text-ink-tertiary">
          Also review our{' '}
          <Link href="/privacy" className="font-semibold text-accent-strong hover:underline">
            Privacy Policy
          </Link>{' '}
          and{' '}
          <Link href="/licenses" className="font-semibold text-accent-strong hover:underline">
            Licenses &amp; Credits
          </Link>
          .
        </p>
      </article>
    </div>
  );
}
