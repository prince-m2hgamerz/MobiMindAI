import type { Metadata } from 'next';
import Image from 'next/image';
import { BrandButton, GlassCard, PageHeader } from '@/components/Glass';
import { APP_ID, APP_VERSION, FIREBASE_PROJECT, LLAMA_COMMIT, PUBLISHER, SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'About',
  description:
    'About MobiMind AI and its publisher M2H Web Solution: mission, architecture, honest limitations, and technical stack.',
};

export default function AboutPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="About"
        title={`Built by ${PUBLISHER}`}
        description="MobiMind AI is an offline-first mobile AI chat app designed to make open-weight language models practical, transparent, and private on everyday Android phones."
      />

      <section className="mx-auto max-w-5xl space-y-6 px-5 sm:px-6">
        <GlassCard className="flex flex-col gap-6 sm:flex-row sm:items-center">
          <Image
            src="/brand/icon-512.png"
            alt="MobiMind AI emblem"
            width={88}
            height={88}
            className="h-22 w-22 rounded-[24px] shadow-md"
          />
          <div>
            <h2 className="font-serif text-2xl font-semibold text-ink">
              Why we built MobiMind AI
            </h2>
            <p className="mt-2 text-sm leading-6 text-ink-secondary">
              Most mobile AI apps send every prompt to a remote API and rely on subscriptions or
              tracking. MobiMind AI takes the opposite approach: download an open-weight model once,
              verify its SHA-256 checksum, and run it locally on your own hardware — with honest RAM
              estimates instead of hype.
            </p>
          </div>
        </GlassCard>

        <GlassCard>
          <h2 className="font-serif text-xl font-semibold text-ink">
            Technical overview
          </h2>
          <dl className="mt-4 divide-y divide-border text-sm">
            {[
              ['Publisher', PUBLISHER],
              ['Application ID', APP_ID],
              ['Release version', APP_VERSION],
              ['Inference engine', `llama.cpp (commit ${LLAMA_COMMIT})`],
              ['Compute mode', 'CPU only (Arm KleidiAI v1.32.0 on arm64-v8a)'],
              ['Supported ABIs', 'arm64-v8a (phones) · x86_64 (emulators)'],
              ['Local database', 'SQLite via Drift (private app storage)'],
              ['Optional cloud project', `Firebase (${FIREBASE_PROJECT}) — Auth & Cloud Firestore`],
              ['Platform status', 'Android ready for Play launch · iOS not available yet'],
              ['Support contact', SUPPORT_EMAIL],
            ].map(([label, value]) => (
              <div key={label} className="grid gap-1 py-3 sm:grid-cols-3 sm:gap-4">
                <dt className="font-medium text-ink-tertiary">{label}</dt>
                <dd className="break-words font-mono text-xs text-ink sm:col-span-2 sm:text-sm">
                  {value}
                </dd>
              </div>
            ))}
          </dl>
        </GlassCard>

        <GlassCard>
          <h2 className="font-serif text-xl font-semibold text-ink">No affiliation notice</h2>
          <p className="mt-2 text-sm leading-6 text-ink-secondary">
            MobiMind AI is independent software by {PUBLISHER} and is not affiliated with or
            endorsed by Google, Meta, Alibaba Qwen, Hugging Face, TinyLlama, or the llama.cpp
            maintainers. Model names and trademarks belong to their respective owners.
          </p>
          <div className="mt-5 flex flex-wrap gap-3">
            <BrandButton href="/licenses" variant="secondary">
              View licenses &amp; credits
            </BrandButton>
            <BrandButton href="/support">Contact us</BrandButton>
          </div>
        </GlassCard>
      </section>
    </div>
  );
}
