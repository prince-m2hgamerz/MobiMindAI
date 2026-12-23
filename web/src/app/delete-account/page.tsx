import type { Metadata } from 'next';
import { Mail, Trash2 } from 'lucide-react';
import { GlassCard, PageHeader } from '@/components/Glass';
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

      <article className="mx-auto max-w-4xl space-y-5 px-5 sm:px-6">
        <GlassCard>
          <div className="flex items-center gap-3">
            <span className="inline-flex h-10 w-10 items-center justify-center rounded-2xl bg-danger-soft text-danger">
              <Trash2 className="h-5 w-5" />
            </span>
            <h2 className="font-serif text-xl font-semibold text-ink">
              Option 1: Delete immediately inside the app (fastest)
            </h2>
          </div>
          <ol className="mt-4 list-decimal space-y-2 pl-6 text-sm leading-6 text-ink-secondary">
            <li>Open <strong className="text-ink">MobiMind AI</strong> on your device.</li>
            <li>Go to <strong className="text-ink">Settings → Account</strong>.</li>
            <li>Scroll to <strong className="text-ink">Danger zone</strong> and tap <strong className="text-ink">Delete account</strong>.</li>
            <li>Confirm <strong className="text-ink">Delete everything</strong>.</li>
          </ol>
          <p className="mt-4 rounded-2xl border border-border bg-surface-alt/70 p-3 text-xs leading-5 text-ink-secondary">
            If prompted to re-authenticate for security, sign out, sign back in, and tap{' '}
            <strong>Delete account</strong> again.
          </p>
        </GlassCard>

        <GlassCard>
          <div className="flex items-center gap-3">
            <span className="inline-flex h-10 w-10 items-center justify-center rounded-2xl bg-accent-soft text-accent-strong">
              <Mail className="h-5 w-5" />
            </span>
            <h2 className="font-serif text-xl font-semibold text-ink">
              Option 2: Request deletion by email
            </h2>
          </div>
          <p className="mt-3 text-sm leading-6 text-ink-secondary">
            If you have uninstalled the app or can no longer sign in, send an email to{' '}
            <a
              href={`mailto:${SUPPORT_EMAIL}?subject=MobiMind%20AI%20%E2%80%94%20Account%20Deletion%20Request`}
              className="font-semibold text-accent-strong hover:underline"
            >
              {SUPPORT_EMAIL}
            </a>{' '}
            with the subject line:
          </p>
          <p className="mt-3 rounded-2xl border border-border bg-surface-alt/70 px-4 py-2.5 font-mono text-xs text-ink">
            MobiMind AI — Account Deletion Request
          </p>
          <p className="mt-3 text-sm leading-6 text-ink-secondary">
            Include the email address used for Google Sign-In or Email/Password. After verifying
            ownership, we complete deletion within <strong className="text-ink">7 business days</strong>.
          </p>
        </GlassCard>

        <GlassCard>
          <h2 className="font-serif text-xl font-semibold text-ink">What gets deleted</h2>
          <ul className="mt-3 list-disc space-y-2 pl-5 text-sm leading-6 text-ink-secondary">
            <li><strong className="text-ink">Firebase Authentication account:</strong> email, display name, profile photo URL, and UID.</li>
            <li><strong className="text-ink">Cloud Firestore synced data:</strong> all documents under <code>users/{'{your UID}'}</code>, including synced conversations and messages.</li>
            <li><strong className="text-ink">Local chats (when deleting in-app):</strong> all conversations and messages saved on the device.</li>
          </ul>
          <p className="mt-4 rounded-2xl border border-border bg-surface-alt/70 p-3 text-xs leading-5 text-ink-secondary">
            <strong>What may be retained or remains local:</strong> voluntary safety reports submitted
            through the in-app Report button may be retained briefly for safety review. Downloaded
            GGUF model files remain on your device until you delete them in Installed Models or
            uninstall the app.
          </p>
        </GlassCard>

        <GlassCard>
          <h2 className="font-serif text-xl font-semibold text-ink">Never signed in?</h2>
          <p className="mt-2 text-sm leading-6 text-ink-secondary">
            If you used MobiMind AI offline without an account, we hold no account or cloud copy of
            your chats. Delete chats inside the app’s <strong>History</strong> tab, or uninstall the
            app to wipe all local chats, settings, and downloaded models.
          </p>
        </GlassCard>
      </article>
    </div>
  );
}
