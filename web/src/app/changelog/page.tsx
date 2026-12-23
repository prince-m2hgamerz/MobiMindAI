import type { Metadata } from 'next';
import { ArrowRight, Download } from 'lucide-react';
import { BadgeNew, PageHeader } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
import {
  APK_SIZE_LABEL,
  APP_VERSION,
  EFFECTIVE_DATE,
  GITHUB_APK_URL,
  GITHUB_RELEASE_PAGE,
  KLEIDIAI_VERSION,
} from '@/lib/site';

export const metadata: Metadata = {
  title: 'Changelog',
  description: 'Release notes for MobiMind AI.',
};

export default function ChangelogPage() {
  return (
    <div className="pb-12">
      <PageHeader eyebrow="Releases" title="Changelog" />

      <section className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        <Reveal>
          <article className="ruled-hover max-w-[740px] pt-6 pb-8">
            <div className="flex flex-wrap items-center gap-3">
              <BadgeNew>New</BadgeNew>
              <span className="mono-label text-ink-muted">
                {EFFECTIVE_DATE} · Build 1
              </span>
            </div>

            <h2 className="mt-4 font-sans text-[26px] font-bold text-ink">
              v{APP_VERSION}
            </h2>

            <div className="mt-6 space-y-5 text-[15px] leading-[22px] text-ink-muted">
              <div>
                <h3 className="font-sans text-[15px] font-bold text-ink">Added</h3>
                <ul className="mt-2 list-disc space-y-1 pl-5">
                  <li>On-device <code className="code-chip">llama.cpp</code> with Arm KleidiAI {KLEIDIAI_VERSION} (16 KB aligned).</li>
                  <li>KV-cache reuse, thermal thread cap, and low-memory unload.</li>
                  <li>39 SHA-256 verified GGUF files grouped under 15 models.</li>
                  <li>Wi-Fi-only toggle and <code className="code-chip">&lt;think&gt;</code> rescue fix.</li>
                  <li>In-app Report button, safety filter, and fixed 6 GB RAM tier.</li>
                  <li>Light mode default and optional Firebase backup (not E2EE).</li>
                </ul>
              </div>

              <div>
                <h3 className="font-sans text-[15px] font-bold text-ink">Pending</h3>
                <ul className="mt-2 list-disc space-y-1 pl-5">
                  <li>Google Play listing and iOS native build.</li>
                  <li>Vulkan GPU offload, background downloads, voice, and PDF chat.</li>
                </ul>
              </div>
            </div>

            <div className="mt-8 flex flex-wrap gap-3">
              <a href={GITHUB_APK_URL} className="btn-primary group">
                <Download className="h-4 w-4" />
                APK ({APK_SIZE_LABEL})
              </a>
              <a
                href={GITHUB_RELEASE_PAGE}
                target="_blank"
                rel="noopener noreferrer"
                className="btn-secondary group"
              >
                GitHub release
                <ArrowRight className="arrow-shift h-4 w-4" />
              </a>
            </div>
          </article>
        </Reveal>
      </section>
    </div>
  );
}
