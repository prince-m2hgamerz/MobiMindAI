import type { Metadata } from 'next';
import Link from 'next/link';
import { PageHeader } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
import { APP_ID, EFFECTIVE_DATE, PUBLISHER, SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Terms of Use',
  description: `Terms of Use for MobiMind AI (${APP_ID}), published by ${PUBLISHER}.`,
};

export default function TermsPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow={`Effective · ${EFFECTIVE_DATE}`}
        title="Terms of Use"
        description={`${PUBLISHER} · ${APP_ID}`}
      />

      <article className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        <div className="max-w-[740px] space-y-7">
          {[
            ['1. Use of the app', 'By using MobiMind AI, you agree to these terms, applicable laws, and the individual license terms of each open-weight model you download.'],
            ['2. Prohibited content', 'You may not use MobiMind AI to generate, seek, or distribute illegal or severely harmful material, including child sexual abuse or exploitation material, self-harm or suicide instructions, weapons/explosives/CBRN instructions, malware, or non-consensual sexual or violent content.'],
            ['3. AI output disclaimer', 'Outputs are generated locally by small quantized open-weight models and may be inaccurate, incomplete, or offensive. Do not rely on MobiMind AI for medical, legal, financial, or emergency advice.'],
            ['4. Third-party models & licenses', 'GGUF model weights are not bundled in the APK. They are downloaded directly from Hugging Face under their publishers’ licenses (such as Apache-2.0, Gemma Terms of Use, and Llama 3.2 Community License).'],
            ['5. Optional account & cloud sync', 'Accounts and cloud backup are optional. Keep your credentials secure, do not misuse the in-app reporting inbox, and delete your account anytime in Settings or via the deletion page.'],
            ['6. Availability & warranty', 'MobiMind AI is provided “as is” without warranties of any kind to the fullest extent permitted by law. Performance depends on your device hardware and available memory.'],
            ['7. Contact', `Questions about these terms may be sent to ${PUBLISHER} at ${SUPPORT_EMAIL}.`],
          ].map(([title, text], idx) => (
            <Reveal key={title} delay={Math.min(idx * 40, 200)}>
              <section className="ruled-hover pt-5">
                <h2 className="font-sans text-[18px] font-bold text-ink">{title}</h2>
                <p className="mt-2 font-serif text-[17px] leading-[25.5px] text-ink-muted">{text}</p>
              </section>
            </Reveal>
          ))}

          <p className="border-t border-hairline pt-5 text-[13px] text-ink-muted">
            See also our{' '}
            <Link href="/privacy" className="font-medium text-ink underline underline-offset-4 hover:opacity-75">
              Privacy Policy
            </Link>
            ,{' '}
            <Link href="/delete-account" className="font-medium text-ink underline underline-offset-4 hover:opacity-75">
              Account &amp; Data Deletion
            </Link>
            , and{' '}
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
