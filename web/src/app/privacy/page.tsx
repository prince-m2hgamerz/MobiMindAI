import type { Metadata } from 'next';
import Link from 'next/link';
import { GlassCard, PageHeader } from '@/components/Glass';
import {
  APP_ID,
  EFFECTIVE_DATE,
  FIREBASE_PROJECT,
  FIRESTORE_REGION,
  PUBLISHER,
  SITE_URL,
  SUPPORT_EMAIL,
} from '@/lib/site';

export const metadata: Metadata = {
  title: 'Privacy Policy',
  description:
    'MobiMind AI privacy policy: chats run on your device, optional cloud sync and content reports use Firebase, and synced chats are not end-to-end encrypted.',
};

export default function PrivacyPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow={`Effective date: ${EFFECTIVE_DATE}`}
        title="Privacy Policy"
        description={`Applies to MobiMind AI (${APP_ID}), published by ${PUBLISHER}. Your chats run on your device; optional cloud sync and content reports use Firebase; synced chats are not end-to-end encrypted.`}
      />

      <article className="mx-auto max-w-4xl space-y-5 px-5 sm:px-6">
        <GlassCard className="border-accent/35">
          <h2 className="font-serif text-xl font-semibold text-ink">Plain-language summary</h2>
          <ul className="mt-3 list-disc space-y-2 pl-5 text-sm leading-6 text-ink-secondary">
            <li><strong className="text-ink">On-device inference:</strong> Prompts and AI replies are generated locally on your phone by llama.cpp with no cloud AI fallback.</li>
            <li><strong className="text-ink">No ads or trackers:</strong> No analytics, crash-reporting, advertising SDKs, ad IDs, or push notifications.</li>
            <li><strong className="text-ink">Optional Firebase features:</strong> Signing in and enabling cloud sync, or submitting an in-app response report, uses Google Firebase (<span className="font-mono text-xs">{FIREBASE_PROJECT}</span>).</li>
            <li><strong className="text-ink">Encryption disclosure:</strong> Synced chats are encrypted in transit (TLS) and at rest by Google Cloud, <strong className="text-ink">NOT end-to-end encrypted</strong>.</li>
          </ul>
        </GlassCard>

        {[
          {
            title: '1. Information stored on your device',
            body: (
              <>
                <p>Everything you create in MobiMind AI is kept in a private SQLite database inside app storage:</p>
                <ul className="mt-2 list-disc space-y-1.5 pl-5">
                  <li>Conversations, message text, timestamps, model used, and system prompt.</li>
                  <li>App settings: theme, generation parameters, selected model, Wi-Fi-only preference, Reduce transparency toggle, and sync preference.</li>
                  <li>Metadata about installed models (name, size, checksum, install time) and download records/partial files.</li>
                  <li>Locally queued response reports until submitted to Firebase.</li>
                </ul>
              </>
            ),
          },
          {
            title: '2. Information we do NOT collect',
            body: (
              <ul className="list-disc space-y-1.5 pl-5">
                <li>No analytics, crash-reporting, or advertising SDKs.</li>
                <li>No advertising identifiers, device fingerprints, or location data.</li>
                <li>No push notifications or Firebase Cloud Messaging tokens.</li>
                <li>No prompts, replies, or chat history sent to any cloud AI service — chats are only uploaded if you turn on optional cloud sync or submit a response report.</li>
                <li>No contacts, photos, microphone, camera, or storage permissions.</li>
              </ul>
            ),
          },
          {
            title: '3. When MobiMind uses the internet',
            body: (
              <ul className="list-disc space-y-1.5 pl-5">
                <li><strong>Model downloads:</strong> Connects over HTTPS only to <code>huggingface.co</code>. Hugging Face receives your IP address and standard headers under its own privacy policy.</li>
                <li><strong>Optional account &amp; sync:</strong> Connects to Firebase Authentication and Cloud Firestore in our dedicated <code>{FIREBASE_PROJECT}</code> project (<code>{FIRESTORE_REGION}</code>).</li>
                <li><strong>Optional response reports:</strong> When you tap the flag icon on an AI reply and submit a report, the reason, optional note, model ID, app version, platform, and (only if checked) a short snippet of that reply and preceding prompt are written to the write-only Firestore <code>content_reports</code> inbox.</li>
                <li><strong>External links:</strong> Tapping a license or repository link opens your browser under that destination’s privacy policy.</li>
              </ul>
            ),
          },
          {
            title: '4. Optional account and cloud sync',
            body: (
              <div className="space-y-3">
                <p>
                  You can use MobiMind AI without an account. If you sign in with Email/Password or
                  Google Sign-In, Firebase Authentication processes your email address, display name
                  (if provided), profile photo URL (if provided by Google), and user ID (UID).
                </p>
                <p>
                  If you turn on cloud sync, conversations and messages are copied to Cloud Firestore
                  under <code>users/{'{your UID}'}</code>. Owner-only security rules restrict read
                  and write access to your authenticated account. Sync uses last-write-wins. Installed
                  models, partial downloads, and app settings are never uploaded.
                </p>
                <p>
                  <strong>Not end-to-end encrypted:</strong> Synced data is encrypted in transit
                  (HTTPS/TLS) and at rest by Google Cloud, not end-to-end encrypted. Keep sync off if
                  you require chats to stay strictly on one device.
                </p>
              </div>
            ),
          },
          {
            title: '5. Deleting your data and account',
            body: (
              <div className="space-y-2">
                <ul className="list-disc space-y-1.5 pl-5">
                  <li><strong>Local chats:</strong> Delete one chat or all chats from Chat history, or uninstall the app to wipe all local data and models.</li>
                  <li><strong>Cloud sync:</strong> Turn off sync anytime in Account to stop uploading/downloading; existing cloud copies remain until deleted.</li>
                  <li><strong>In-app account deletion:</strong> Open <strong>Settings → Account → Danger zone → Delete account</strong> to remove your synced Firestore data, Firebase Auth account, and local chats.</li>
                  <li><strong>Web / email request:</strong> See our{' '}
                    <Link href="/delete-account" className="font-semibold text-accent-strong hover:underline">
                      Account &amp; Data Deletion page
                    </Link>{' '}
                    ({SITE_URL}/delete-account) or email{' '}
                    <a href={`mailto:${SUPPORT_EMAIL}`} className="font-semibold text-accent-strong hover:underline">
                      {SUPPORT_EMAIL}
                    </a>.
                  </li>
                </ul>
              </div>
            ),
          },
          {
            title: '6. Sharing, retention, and security',
            body: (
              <div className="space-y-2">
                <p>
                  We do not sell personal data or share it for marketing. Data is processed only by
                  the infrastructure providers needed for optional online features: Google Firebase
                  (auth, sync, safety reports) and Hugging Face (model file hosting).
                </p>
                <p>
                  Model downloads are allowlisted to HTTPS <code>huggingface.co</code> and checked
                  against a SHA-256 digest before installation. Firestore rules deny all access
                  outside owner paths and restrict <code>content_reports</code> to validated
                  write-only creation.
                </p>
              </div>
            ),
          },
          {
            title: '7. Children, rights, and updates',
            body: (
              <div className="space-y-2">
                <p>
                  MobiMind AI is not directed to children under 13 (or the minimum age required in
                  your country). Depending on your jurisdiction (such as GDPR or India’s DPDP Act),
                  you may have rights to access, correct, or erase your account data.
                </p>
                <p>
                  Material updates to this policy will appear inside the app and at{' '}
                  <code>{SITE_URL}/privacy</code> with an updated effective date.
                </p>
              </div>
            ),
          },
          {
            title: '8. Contact',
            body: (
              <p>
                {PUBLISHER} · MobiMind AI ({APP_ID}) — email{' '}
                <a href={`mailto:${SUPPORT_EMAIL}`} className="font-semibold text-accent-strong hover:underline">
                  {SUPPORT_EMAIL}
                </a>
                .
              </p>
            ),
          },
        ].map((section) => (
          <GlassCard key={section.title}>
            <h2 className="font-serif text-xl font-semibold text-ink">{section.title}</h2>
            <div className="mt-3 text-sm leading-6 text-ink-secondary">{section.body}</div>
          </GlassCard>
        ))}
      </article>
    </div>
  );
}
