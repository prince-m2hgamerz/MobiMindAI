import type { Metadata } from 'next';
import Image from 'next/image';
import { BrandButton, PageHeader } from '@/components/Glass';
import {
  APP_ID,
  APP_VERSION,
  FIREBASE_PROJECT,
  GITHUB_REPO_URL,
  KLEIDIAI_VERSION,
  LLAMA_COMMIT,
  PUBLISHER,
  SUPPORT_EMAIL,
} from '@/lib/site';

export const metadata: Metadata = {
  title: 'About',
  description:
    'About MobiMind AI and its publisher M2H Web Solution: mission, architecture, honest limitations, and technical stack.',
};

export default function AboutPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Publisher"
        title="About MobiMind AI"
        statementLead={PUBLISHER}
        statementRest="built MobiMind AI to make open-weight language models practical, transparent, and private on everyday Android phones."
        description="No remote AI APIs, no tracking SDKs, and no inflated speed claims—just verified GGUF weights running locally on your own hardware."
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <div className="paper-card flex flex-col gap-6 p-8 sm:flex-row sm:items-start">
          <Image
            src="/brand/icon-512.png"
            alt="MobiMind AI emblem"
            width={72}
            height={72}
            className="h-[72px] w-[72px] shrink-0 rounded-[4px] border border-hairline"
          />
          <div className="max-w-[632px]">
            <p className="mono-label text-ink-muted">Why we built it</p>
            <h2 className="mt-2 font-sans text-[21px] font-bold leading-[27px] text-ink">
              Local-first software with honest hardware math
            </h2>
            <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
              Most mobile AI apps send every prompt to a remote server and rely
              on subscriptions or behavioral tracking. MobiMind AI takes the
              opposite approach: download an open-weight model once, verify its
              SHA-256 checksum, and run it locally on your own CPU—with
              conservative RAM estimates instead of marketing hype.
            </p>
          </div>
        </div>

        <section className="max-w-[820px]">
          <p className="mono-label text-ink-muted">Specifications</p>
          <h2 className="mt-2 font-sans text-[26px] font-bold leading-[31px] text-ink">
            Technical overview
          </h2>
          <dl className="mt-6 border-b border-hairline">
            {[
              ['Publisher', PUBLISHER],
              ['Application ID', APP_ID],
              ['Release version', APP_VERSION],
              ['Inference engine', `llama.cpp (commit ${LLAMA_COMMIT})`],
              ['Compute mode', `CPU only (Arm KleidiAI ${KLEIDIAI_VERSION} on arm64-v8a)`],
              ['Supported ABIs', 'arm64-v8a (phones) · x86_64 (emulators)'],
              ['Local database', 'SQLite via Drift (private app storage)'],
              ['Optional cloud project', `Firebase (${FIREBASE_PROJECT}) — Auth & Cloud Firestore`],
              ['Platform status', 'Android APK available · Google Play pending · iOS not available yet'],
              ['Support contact', SUPPORT_EMAIL],
            ].map(([label, value]) => (
              <div
                key={label}
                className="grid gap-1 border-t border-hairline py-4 sm:grid-cols-3 sm:gap-4"
              >
                <dt className="text-[14px] text-ink-muted">{label}</dt>
                <dd className="break-words font-mono text-[12px] leading-[20px] text-ink sm:col-span-2">
                  {value}
                </dd>
              </div>
            ))}
          </dl>
        </section>

        <section className="max-w-[740px] border-t border-hairline pt-8">
          <h2 className="font-sans text-[21px] font-bold leading-[27px] text-ink">
            No affiliation notice
          </h2>
          <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
            MobiMind AI is independent software by {PUBLISHER} and is not
            affiliated with or endorsed by Google, Meta, Alibaba Qwen, Hugging
            Face, TinyLlama, or the llama.cpp maintainers. Model names and
            trademarks belong to their respective owners.
          </p>
          <div className="mt-6 flex flex-wrap gap-3">
            <BrandButton href="/licenses" variant="secondary">
              Licenses &amp; credits
            </BrandButton>
            <BrandButton href={GITHUB_REPO_URL} variant="secondary" external>
              GitHub repository
            </BrandButton>
            <BrandButton href="/support">Contact us</BrandButton>
          </div>
        </section>
      </section>
    </div>
  );
}
