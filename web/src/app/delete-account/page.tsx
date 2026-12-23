import type { Metadata } from 'next';
import { Mail } from 'lucide-react';
import { PageHeader, RelatedMeta } from '@/components/Glass';
import { APP_ID, PUBLISHER, SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Account & Data Deletion',
  description:
    'How to permanently delete your MobiMind AI account, cloud-synced Firestore chats, and local device data.',
};

export default function DeleteAccountPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Data deletion"
        title="Delete your account and data"
        description={`Official account and data deletion instructions for MobiMind AI (${APP_ID}), published by ${PUBLISHER}.`}
      />

      <article className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        <div className="max-w-[740px] space-y-8">
          <section className="paper-card p-8">
            <RelatedMeta label="Option 01" trailing="FASTEST" />
            <h2 className="mt-4 font-sans text-[21px] font-bold text-ink">
              Delete immediately inside the app
            </h2>
            <ol className="mt-4 list-decimal space-y-2 pl-5 font-serif text-[17px] leading-[25.5px] text-ink-muted">
              <li>Open <strong className="font-semibold text-ink">MobiMind AI</strong> on your device.</li>
              <li>Go to <strong className="font-semibold text-ink">Settings → Account</strong>.</li>
              <li>Scroll to <strong className="font-semibold text-ink">Danger zone</strong> and tap <strong className="font-semibold text-ink">Delete account</strong>.</li>
              <li>Confirm <strong className="font-semibold text-ink">Delete everything</strong>.</li>
            </ol>
            <p className="mt-5 border-t border-hairline pt-4 text-[13px] leading-[20px] text-ink-muted">
              If prompted to re-authenticate for security, sign out, sign back
              in, and tap <strong className="text-ink">Delete account</strong>{' '}
              again.
            </p>
          </section>

          <section className="paper-card p-8">
            <RelatedMeta label="Option 02" trailing="EMAIL" />
            <h2 className="mt-4 font-sans text-[21px] font-bold text-ink">
              Request deletion by email
            </h2>
            <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
              If you have uninstalled the app or can no longer sign in, send an
              email to{' '}
              <a
                href={`mailto:${SUPPORT_EMAIL}?subject=MobiMind%20AI%20%E2%80%94%20Account%20Deletion%20Request`}
                className="font-medium text-ink underline underline-offset-4 hover:opacity-75"
              >
                {SUPPORT_EMAIL}
              </a>{' '}
              with the subject line:
            </p>
            <p className="mt-4 rounded-[8px] border border-hairline bg-surface-strong px-4 py-2.5 font-mono text-[13px] text-ink">
              MobiMind AI — Account Deletion Request
            </p>
            <p className="mt-4 text-[15px] leading-[22px] text-ink-muted">
              Include the email address used for Google Sign-In or
              Email/Password. After verifying ownership, we complete deletion
              within <strong className="font-semibold text-ink">7 business days</strong>.
            </p>
            <div className="mt-6">
              <a
                href={`mailto:${SUPPORT_EMAIL}?subject=MobiMind%20AI%20%E2%80%94%20Account%20Deletion%20Request`}
                className="btn-primary"
              >
                <Mail className="h-4 w-4" />
                Email deletion request
              </a>
            </div>
          </section>

          <section className="border-t border-hairline pt-6">
            <h2 className="font-sans text-[21px] font-bold text-ink">
              What gets deleted
            </h2>
            <ul className="mt-4 list-disc space-y-2 pl-5 font-serif text-[17px] leading-[25.5px] text-ink-muted">
              <li>
                <strong className="font-semibold text-ink">Firebase Authentication account:</strong> email, display name, profile photo URL, and UID.
              </li>
              <li>
                <strong className="font-semibold text-ink">Cloud Firestore synced data:</strong> all documents under <code className="code-chip">users/{'{your UID}'}</code>, including synced conversations and messages.
              </li>
              <li>
                <strong className="font-semibold text-ink">Local chats (when deleting in-app):</strong> all conversations and messages saved on the device.
              </li>
            </ul>
            <p className="mt-4 text-[14px] leading-[21px] text-ink-muted">
              <strong className="text-ink">What may be retained or remains local:</strong>{' '}
              voluntary safety reports submitted through the in-app Report button
              may be retained briefly for safety review. Downloaded GGUF model
              files remain on your device until you delete them in Installed
              Models or uninstall the app.
            </p>
          </section>

          <section className="border-t border-hairline pt-6">
            <h2 className="font-sans text-[21px] font-bold text-ink">
              Never signed in?
            </h2>
            <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
              If you used MobiMind AI offline without an account, we hold no
              account or cloud copy of your chats. Delete chats inside the app’s{' '}
              <strong className="font-semibold text-ink">History</strong> tab, or
              uninstall the app to wipe all local chats, settings, and downloaded
              models.
            </p>
          </section>
        </div>
      </article>
    </div>
  );
}
