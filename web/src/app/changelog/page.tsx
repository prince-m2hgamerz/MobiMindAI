import type { Metadata } from 'next';
import { GlassCard, PageHeader, Pill } from '@/components/Glass';
import { APP_VERSION, EFFECTIVE_DATE, KLEIDIAI_VERSION } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Changelog',
  description: 'Release notes and honest engineering changes for MobiMind AI.',
};

export default function ChangelogPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Changelog"
        title="Release history"
        description="Honest notes covering shipped app capabilities and known platform status."
      />

      <section className="mx-auto max-w-4xl space-y-5 px-5 sm:px-6">
        <GlassCard>
          <div className="flex flex-wrap items-center justify-between gap-2">
            <h2 className="font-serif text-2xl font-semibold text-ink">
              v{APP_VERSION} (Build 1)
            </h2>
            <Pill tone="accent">Preparing for Google Play · {EFFECTIVE_DATE}</Pill>
          </div>

          <div className="mt-5 space-y-4 text-sm leading-6 text-ink-secondary">
            <div>
              <h3 className="font-semibold text-ink">Core app</h3>
              <ul className="mt-1.5 list-disc space-y-1 pl-5">
                <li>Offline-first Android AI chat powered by vendored llama.cpp via Dart FFI isolate.</li>
                <li>Arm KleidiAI {KLEIDIAI_VERSION} enabled for arm64-v8a with 16 KB ELF page-size alignment.</li>
                <li>KV-cache prefix reuse, prompt prefill batch bump (512 on cool ≥ 2 GiB safe-budget devices), thermal throttling protection, and automatic idle model unload on memory pressure.</li>
                <li>Resumable SHA-256 verified downloads from allowlisted huggingface.co HTTPS URLs with Wi-Fi-only toggle.</li>
                <li>39 GGUF files grouped under 15 base models with Smaller / Balanced / Better chips and Hindi &amp; multilingual guidance.</li>
                <li>Reasoning model fix for Qwen3 / SmolLM3 (&lt;think&gt; filtering, history stripping, rescue retry).</li>
              </ul>
            </div>

            <div>
              <h3 className="font-semibold text-ink">Safety, privacy &amp; UX</h3>
              <ul className="mt-1.5 list-disc space-y-1 pl-5">
                <li>In-app Report response button on every AI reply backed by write-only Firestore <code>/content_reports</code> rules.</li>
                <li>On-device safety filter screening severe restricted prompts and outputs (with crisis helpline info for self-harm).</li>
                <li>Fixed 6 GB RAM tier classification (~5.1–5.5 GiB usable now maps to 6 – 8 GB).</li>
                <li>Apple iOS-inspired Liquid Glass UI (pearl light / obsidian dark), terracotta accent, and Reduce transparency toggle.</li>
                <li>Optional Firebase Auth (Email/Password &amp; Google Sign-In) and Cloud Firestore chat backup (not end-to-end encrypted).</li>
              </ul>
            </div>

            <div>
              <h3 className="font-semibold text-ink">Not yet included</h3>
              <ul className="mt-1.5 list-disc space-y-1 pl-5">
                <li>iOS native build (not available yet) and Sign in with Apple.</li>
                <li>GPU/Vulkan offload, foreground download service, PDF chat, offline voice/TTS, and local GGUF file import.</li>
              </ul>
            </div>
          </div>
        </GlassCard>
      </section>
    </div>
  );
}
