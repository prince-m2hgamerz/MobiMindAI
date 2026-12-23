import type { Metadata } from 'next';
import { ArrowRight, Download } from 'lucide-react';
import { BadgeNew, PageHeader } from '@/components/Glass';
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
  description: 'Release notes and honest engineering changes for MobiMind AI.',
};

export default function ChangelogPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Release notes"
        title="Changelog"
        description="Honest engineering notes covering shipped app capabilities, verification, and known platform limits."
      />

      <section className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        {/* release-row: unboxed top-ruled layout */}
        <article className="max-w-[780px] border-t border-hairline pt-6 pb-8">
          <div className="flex flex-wrap items-center gap-3">
            <BadgeNew>New</BadgeNew>
            <span className="mono-label text-ink-muted">
              {EFFECTIVE_DATE} · Build 1 · GitHub Release APK
            </span>
          </div>

          <h2 className="mt-4 font-sans text-[26px] font-bold leading-[31px] text-ink">
            MobiMind AI v{APP_VERSION}
          </h2>
          <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
            First signed Android release APK ({APK_SIZE_LABEL}), prepared for
            Google Play launch and distributed directly via GitHub Releases.
          </p>

          <div className="mt-8 space-y-6 text-[15px] leading-[22px] text-ink-muted">
            <div>
              <h3 className="font-sans text-[16px] font-bold text-ink">Core app</h3>
              <ul className="mt-2 list-disc space-y-1.5 pl-5">
                <li>Offline-first Android AI chat powered by vendored llama.cpp via Dart FFI isolate.</li>
                <li>Arm KleidiAI {KLEIDIAI_VERSION} enabled for arm64-v8a with 16 KB ELF page-size alignment.</li>
                <li>KV-cache prefix reuse, prompt prefill batch bump (512 on cool ≥ 2 GiB safe-budget devices), thermal throttling protection, and automatic idle model unload on memory pressure.</li>
                <li>Resumable SHA-256 verified downloads from allowlisted huggingface.co HTTPS URLs with Wi-Fi-only toggle.</li>
                <li>39 GGUF files grouped under 15 base models with Smaller / Balanced / Better chips and Hindi &amp; multilingual guidance.</li>
                <li>Reasoning model fix for Qwen3 / SmolLM3 (<code className="code-chip">&lt;think&gt;</code> filtering, history stripping, rescue retry).</li>
              </ul>
            </div>

            <div>
              <h3 className="font-sans text-[16px] font-bold text-ink">Safety, privacy &amp; UX</h3>
              <ul className="mt-2 list-disc space-y-1.5 pl-5">
                <li>In-app Report response button on every AI reply backed by write-only Firestore <code className="code-chip">/content_reports</code> rules.</li>
                <li>On-device safety filter screening severe restricted prompts and outputs (with crisis helpline info for self-harm).</li>
                <li>Fixed 6 GB RAM tier classification (~5.1–5.5 GiB usable now maps to 6 – 8 GB).</li>
                <li>Light mode set as default; reduced scrolling blur passes for smoother navigation and added personalized greetings.</li>
                <li>Optional Firebase Auth (Email/Password &amp; Google Sign-In) and Cloud Firestore chat backup (not end-to-end encrypted).</li>
              </ul>
            </div>

            <div>
              <h3 className="font-sans text-[16px] font-bold text-ink">Not yet included</h3>
              <ul className="mt-2 list-disc space-y-1.5 pl-5">
                <li>iOS native build (not available yet) and Sign in with Apple.</li>
                <li>GPU/Vulkan offload, foreground download service, PDF chat, offline voice/TTS, and local GGUF file import.</li>
              </ul>
            </div>
          </div>

          <div className="mt-8 flex flex-wrap gap-3">
            <a href={GITHUB_APK_URL} className="btn-primary">
              <Download className="h-4 w-4" />
              Download APK ({APK_SIZE_LABEL})
            </a>
            <a
              href={GITHUB_RELEASE_PAGE}
              target="_blank"
              rel="noopener noreferrer"
              className="btn-small h-[36px] px-4 text-[14px]"
            >
              View release
              <ArrowRight className="h-3.5 w-3.5" />
            </a>
          </div>
        </article>
      </section>
    </div>
  );
}
