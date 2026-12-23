import type { Metadata } from 'next';
import Link from 'next/link';
import { PageHeader, Pill } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
import { APP_ID, EFFECTIVE_DATE, PUBLISHER, SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Terms of Use (Draft)',
  description: 'Draft Terms of Use for MobiMind AI pending legal review.',
};

export default function TermsPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Draft"
        title="Terms of Use"
        description={`${PUBLISHER} · ${APP_ID} · Placeholder date: ${EFFECTIVE_DATE}`}
      />

      <article className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        <div className="max-w-[740px] space-y-7">
          <Reveal>
            <div className="paper-card p-6">
              <Pill tone="warning">Draft — review before launch</Pill>
              <p className="mt-2.5 text-[14px] text-ink-muted">
                Starting draft prepared for {PUBLISHER}, not legal advice.
              </p>
            </div>
          </Reveal>

          {[
            ['1. Use', 'You agree to follow applicable laws and each downloaded model’s license terms.'],
            ['2. Prohibited content', 'No CSAM, self-harm instructions, explosives/CBRN, malware, or severe violence.'],
            ['3. AI outputs', 'Small on-device models can make mistakes. Do not rely on them for medical, legal, or emergency advice.'],
            ['4. Models', 'GGUF weights are hosted on Hugging Face under third-party licenses (Apache-2.0, Gemma, Llama 3.2).'],
            ['5. Accounts', 'Accounts and sync are optional. Do not abuse the reporting inbox.'],
            ['6. Warranty', `Provided “as is” without warranties to the fullest extent permitted by law. Contact ${SUPPORT_EMAIL}.`],
          ].map(([title, text], idx) => (
            <Reveal key={title} delay={Math.min(idx * 40, 200)}>
              <section className="ruled-hover pt-5">
                <h2 className="font-sans text-[18px] font-bold text-ink">{title}</h2>
                <p className="mt-2 font-serif text-[17px] leading-[25.5px] text-ink-muted">{text}</p>
              </section>
            </Reveal>
          ))}

          <p className="border-t border-hairline pt-5 text-[13px] text-ink-muted">
            See also{' '}
            <Link href="/privacy" className="font-medium text-ink underline underline-offset-4 hover:opacity-75">
              Privacy Policy
            </Link>{' '}
            and{' '}
            <Link href="/licenses" className="font-medium text-ink underline underline-offset-4 hover:opacity-75">
              Licenses
            </Link>
            .
          </p>
        </div>
      </article>
    </div>
  );
}
