import type { Metadata } from 'next';
import Link from 'next/link';
import { PageHeader } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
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
    'MobiMind AI privacy policy: on-device chats, optional Firebase sync and content reports, and non-E2EE disclosure.',
};

export default function PrivacyPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow={`Effective · ${EFFECTIVE_DATE}`}
        title="Privacy Policy"
        description={`${PUBLISHER} · ${APP_ID}`}
      />

      <article className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        <div className="max-w-[740px] space-y-8">
          <Reveal>
            <section className="paper-card p-8">
              <p className="mono-label text-ink-muted">Summary</p>
              <ul className="mt-3 list-disc space-y-1.5 pl-5 font-serif text-[17px] leading-[25.5px] text-ink-muted">
                <li>Chats run locally via <code className="code-chip">llama.cpp</code> with zero cloud AI fallback.</li>
                <li>No ads, analytics, crash-reporting SDKs, ad IDs, or push notifications.</li>
                <li>Optional sync and content reports use Firebase (<code className="code-chip">{FIREBASE_PROJECT}</code>).</li>
                <li>Synced chats use TLS and encryption at rest—<strong className="font-semibold text-ink">not end-to-end encrypted</strong>.</li>
              </ul>
            </section>
          </Reveal>

          {[
            {
              title: '1. Stored on your device',
              body: (
                <p>
                  Conversations, messages, timestamps, model metadata, partial
                  downloads, app settings, and locally queued safety reports live
                  in private SQLite storage.
                </p>
              ),
            },
            {
              title: '2. Not collected',
              body: (
                <p>
                  No analytics, ads, device fingerprints, location, contacts,
                  photos, microphone, camera, or storage permissions. Prompts are
                  never sent to a cloud AI service.
                </p>
              ),
            },
            {
              title: '3. Internet usage',
              body: (
                <ul className="list-disc space-y-1.5 pl-5">
                  <li><strong>Model downloads:</strong> HTTPS <code className="code-chip">huggingface.co</code> only.</li>
                  <li><strong>Optional account &amp; sync:</strong> Firebase Auth &amp; Firestore (<code className="code-chip">{FIRESTORE_REGION}</code>).</li>
                  <li><strong>Response reports:</strong> Reason, optional note, model ID, version, platform, and optional short snippet written to write-only <code className="code-chip">content_reports</code>.</li>
                </ul>
              ),
            },
            {
              title: '4. Optional account & cloud sync',
              body: (
                <p>
                  Email/Password or Google Sign-In stores email, display name,
                  photo URL, and UID. Enabling sync copies chats under{' '}
                  <code className="code-chip">users/{'{UID}'}</code> with
                  owner-only rules (last-write-wins). Models and settings never
                  upload. Synced data is <strong className="font-semibold text-ink">not end-to-end encrypted</strong>.
                </p>
              ),
            },
            {
              title: '5. Deleting data & account',
              body: (
                <p>
                  Clear local chats in History, turn off sync in Account, delete
                  immediately via <strong>Settings → Account → Delete account</strong>,
                  or see{' '}
                  <Link href="/delete-account" className="font-medium text-ink underline underline-offset-4 hover:opacity-75">
                    {SITE_URL}/delete-account
                  </Link>
                  .
                </p>
              ),
            },
            {
              title: '6. Sharing, children & contact',
              body: (
                <p>
                  We do not sell data. Only Firebase and Hugging Face process
                  requests for online features. Not directed to children under
                  13. Updates appear at <code className="code-chip">{SITE_URL}/privacy</code>.
                  Contact{' '}
                  <a href={`mailto:${SUPPORT_EMAIL}`} className="font-medium text-ink underline underline-offset-4 hover:opacity-75">
                    {SUPPORT_EMAIL}
                  </a>
                  .
                </p>
              ),
            },
          ].map((section, idx) => (
            <Reveal key={section.title} delay={Math.min(idx * 40, 200)}>
              <section className="ruled-hover pt-6">
                <h2 className="font-sans text-[19px] font-bold text-ink">
                  {section.title}
                </h2>
                <div className="mt-2.5 font-serif text-[17px] leading-[25.5px] text-ink-muted">
                  {section.body}
                </div>
              </section>
            </Reveal>
          ))}
        </div>
      </article>
    </div>
  );
}
