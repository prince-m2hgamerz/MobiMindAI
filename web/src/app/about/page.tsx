import type { Metadata } from 'next';
import Image from 'next/image';
import { BrandButton, PageHeader } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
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
  description: `About MobiMind AI by ${PUBLISHER}.`,
};

export default function AboutPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Publisher"
        title="About"
        statementLead={PUBLISHER}
        statementRest="builds local-first AI tools for everyday Android phones."
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <Reveal>
          <div className="paper-card flex flex-col gap-5 p-8 sm:flex-row sm:items-center">
            <Image
              src="/brand/icon-512.png"
              alt="MobiMind AI"
              width={64}
              height={64}
              className="h-16 w-16 shrink-0 rounded-[4px] border border-hairline"
            />
            <p className="max-w-[560px] font-serif text-[18px] leading-[27px] text-ink-muted">
              Download open-weight models once, verify their SHA-256 checksum,
              and run them locally—no ads, no trackers, no cloud AI fallback.
            </p>
          </div>
        </Reveal>

        <Reveal delay={60}>
          <section className="max-w-[780px]">
            <p className="mono-label text-ink-muted">Specs</p>
            <dl className="mt-4 border-b border-hairline">
              {[
                ['Publisher', PUBLISHER],
                ['App ID', APP_ID],
                ['Version', APP_VERSION],
                ['Engine', `llama.cpp (${LLAMA_COMMIT.slice(0, 12)})`],
                ['Compute', `CPU only · KleidiAI ${KLEIDIAI_VERSION}`],
                ['Database', 'SQLite via Drift'],
                ['Optional cloud', `Firebase (${FIREBASE_PROJECT})`],
                ['Status', 'Android APK · Play pending · No iOS'],
                ['Contact', SUPPORT_EMAIL],
              ].map(([label, value]) => (
                <div
                  key={label}
                  className="ruled-hover grid gap-1 py-3.5 sm:grid-cols-3 sm:gap-4"
                >
                  <dt className="text-[14px] text-ink-muted">{label}</dt>
                  <dd className="break-words font-mono text-[12px] text-ink sm:col-span-2">
                    {value}
                  </dd>
                </div>
              ))}
            </dl>
          </section>
        </Reveal>

        <Reveal delay={100}>
          <div className="flex flex-wrap gap-3">
            <BrandButton href="/licenses" variant="secondary">
              Licenses
            </BrandButton>
            <BrandButton href={GITHUB_REPO_URL} variant="secondary" external>
              GitHub
            </BrandButton>
            <BrandButton href="/support">Contact</BrandButton>
          </div>
          <p className="mt-5 text-[12px] text-ink-muted">
            Independent software. Not affiliated with Google, Meta, Alibaba
            Qwen, Hugging Face, or llama.cpp.
          </p>
        </Reveal>
      </section>
    </div>
  );
}
