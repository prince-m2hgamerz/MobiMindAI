import type { Metadata } from 'next';
import { BrandButton, PageHeader } from '@/components/Glass';
import { KLEIDIAI_VERSION } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Features',
  description:
    'Explore everything MobiMind AI includes: on-device llama.cpp inference with Arm KleidiAI, grouped model cards, resumable SHA-256 downloads, and built-in safety.',
};

const FEATURES = [
  {
    index: '01',
    title: 'Offline-first AI chat',
    body: 'Download a verified GGUF model once, then chat, search history, and adjust settings without mobile data or Wi-Fi. There is no cloud AI fallback.',
  },
  {
    index: '02',
    title: `llama.cpp + Arm KleidiAI ${KLEIDIAI_VERSION}`,
    body: 'Runs inside a dedicated Dart isolate via FFI so scrolling stays responsive. arm64-v8a includes runtime-dispatched Arm KleidiAI CPU kernels, KV-cache prefix reuse, and 16 KB ELF page-size alignment.',
  },
  {
    index: '03',
    title: 'Full streaming chat controls',
    body: 'Live streaming replies with Stop, Regenerate, Edit & resend, Copy, GFM Markdown, syntax-highlighted code blocks, and reasoning-tag filtering (<think>) with rescue retry.',
  },
  {
    index: '04',
    title: 'Honest device fit estimates',
    body: 'Reads total and available RAM, free storage, CPU cores, ABI, and thermal state directly from Android. Correctly maps reserved 6 GB phones (~5.1–5.5 GiB usable) into the 6–8 GB tier.',
  },
  {
    index: '05',
    title: 'Resumable, checksum-verified downloads',
    body: 'Fetches only from allowlisted huggingface.co HTTPS URLs with HTTP Range resume, pause/retry/cancel, Wi-Fi-only toggle, storage checks, and SHA-256 verification before installation.',
  },
  {
    index: '06',
    title: 'Grouped models & Hindi guidance',
    body: 'Quantizations are grouped under one card per model as Smaller, Balanced, and Better. Technical codes stay under Advanced details. Includes Hindi & multilingual labels for Qwen2.5, Qwen3, and Gemma 3.',
  },
  {
    index: '07',
    title: 'Thermal & low-memory protection',
    body: 'Caps decode threads at 2 and disables blur automatically when Android reports thermal throttling, warns in chat, and unloads idle models on low-memory callbacks.',
  },
  {
    index: '08',
    title: 'Light-first Liquid Glass app UI',
    body: 'Pearl light mode by default and obsidian dark mode using Inter and Lora typography, terracotta accents, and an accessibility Reduce transparency toggle.',
  },
  {
    index: '09',
    title: 'In-app safety filter & reporting',
    body: 'Screens severely harmful prompts and outputs (CSAM, self-harm with crisis helplines, explosives/CBRN, malware, severe violence) and puts a Report button on every AI reply.',
  },
  {
    index: '10',
    title: 'Local SQLite history & Discover',
    body: 'Conversations, installed model metadata, and settings live in a private Drift SQLite database. Includes a clean 2-column Discover prompt library.',
  },
  {
    index: '11',
    title: 'Optional Firebase account & sync',
    body: 'No account required. Sign in with Email/Password or Google only if you want cloud backup across devices. Synced chats are encrypted in transit and at rest, not end-to-end encrypted.',
  },
  {
    index: '12',
    title: 'Minimal permissions & zero ads',
    body: 'Only INTERNET and ACCESS_NETWORK_STATE are requested by the app. Zero ads, zero analytics SDKs, zero advertising IDs, and zero push notifications.',
  },
];

export default function FeaturesPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Capabilities"
        title="Features"
        statementLead="Private AI"
        statementRest="built around real Android hardware, memory ceilings, and offline reliability."
        description="Every capability below is implemented in MobiMind AI v1.0.0. GPU/Vulkan offload, foreground-service downloads, voice input, PDF chat, and iOS native builds are not shipped yet."
        actions={
          <>
            <BrandButton href="/models">Explore the model catalog</BrandButton>
            <BrandButton href="/device-guide" variant="secondary">
              Check RAM tiers
            </BrandButton>
          </>
        }
      />

      <section className="mx-auto max-w-[1280px] space-y-16 px-5 sm:px-10 lg:px-20">
        <div className="grid gap-x-10 gap-y-10 md:grid-cols-2 lg:grid-cols-3">
          {FEATURES.map((f) => (
            <div key={f.index} className="border-t border-hairline pt-5">
              <p className="mono-label text-ink-muted">{f.index}</p>
              <h2 className="mt-2.5 font-sans text-[18px] font-bold leading-[24px] text-ink">
                {f.title}
              </h2>
              <p className="mt-2 text-[15px] leading-[22px] text-ink-muted">
                {f.body}
              </p>
            </div>
          ))}
        </div>

        <div className="paper-card p-8">
          <p className="mono-label text-ink-muted">Transparency note</p>
          <h2 className="mt-3 font-sans text-[21px] font-bold leading-[27px] text-ink">
            Honest limitations in v1.0.0
          </h2>
          <ul className="mt-4 list-disc space-y-2 pl-5 font-serif text-[17px] leading-[25.5px] text-ink-muted">
            <li>Inference runs on CPU only; Vulkan, OpenCL, and Metal GPU offload are disabled.</li>
            <li>Downloads run while the app is open; if Android terminates the app, tasks pause and resume from their partial offset next launch.</li>
            <li>iOS project configuration exists in the repository, but the native iOS binary is not available yet.</li>
            <li>Small quantized models are less capable than large cloud models and can make mistakes — always verify important answers.</li>
          </ul>
        </div>
      </section>
    </div>
  );
}
