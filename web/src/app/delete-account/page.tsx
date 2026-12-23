import type { Metadata } from 'next';
import { Mail } from 'lucide-react';
import { PageHeader, RelatedMeta } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
import { APP_ID, PUBLISHER, SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Account & Data Deletion',
  description:
    'Delete your MobiMind AI account, synced Firestore chats, and local device data.',
};

export default function DeleteAccountPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Data deletion"
        title="Delete your account"
        description={`${PUBLISHER} · ${APP_ID}`}
      />

      <article className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        <div className="max-w-[740px] space-y-6">
          <Reveal>
            <section className="paper-card card-interactive p-8">
              <RelatedMeta label="Option 01" trailing="FASTEST" />
              <h2 className="mt-4 font-sans text-[21px] font-bold text-ink">
                In-app deletion
              </h2>
              <ol className="mt-3 list-decimal space-y-1.5 pl-5 font-serif text-[17px] leading-[25.5px] text-ink-muted">
                <li>Open <strong className="text-ink">Settings → Account</strong>.</li>
                <li>Tap <strong className="text-ink">Danger zone → Delete account</strong>.</li>
                <li>Confirm <strong className="text-ink">Delete everything</strong>.</li>
              </ol>
            </section>
          </Reveal>

          <Reveal delay={70}>
            <section className="paper-card card-interactive p-8">
              <RelatedMeta label="Option 02" trailing="EMAIL" />
              <h2 className="mt-4 font-sans text-[21px] font-bold text-ink">
                Email request
              </h2>
              <p className="mt-2 text-[15px] text-ink-muted">
                Email your sign-in address to{' '}
                <a
                  href={`mailto:${SUPPORT_EMAIL}?subject=MobiMind%20AI%20%E2%80%94%20Account%20Deletion%20Request`}
                  className="font-medium text-ink underline underline-offset-4 hover:opacity-75"
                >
                  {SUPPORT_EMAIL}
                </a>
                . Completed within <strong className="text-ink">7 business days</strong>.
              </p>
              <div className="mt-5">
                <a
                  href={`mailto:${SUPPORT_EMAIL}?subject=MobiMind%20AI%20%E2%80%94%20Account%20Deletion%20Request`}
                  className="btn-primary"
                >
                  <Mail className="h-4 w-4" />
                  Email deletion request
                </a>
              </div>
            </section>
          </Reveal>

          <Reveal delay={110}>
            <section className="ruled-hover pt-6">
              <h2 className="font-sans text-[18px] font-bold text-ink">
                Deleted vs. retained
              </h2>
              <ul className="mt-3 list-disc space-y-1.5 pl-5 text-[15px] text-ink-muted">
                <li><strong className="text-ink">Deleted:</strong> Firebase Auth account, Firestore <code className="code-chip">users/{'{UID}'}</code> chats, and local chats (in-app flow).</li>
                <li><strong className="text-ink">Retained / local:</strong> voluntary safety reports briefly for review; downloaded GGUF files stay until uninstalled.</li>
                <li><strong className="text-ink">No account?</strong> We store nothing—clear History or uninstall the app.</li>
              </ul>
            </section>
          </Reveal>
        </div>
      </article>
    </div>
  );
}
