import type { Metadata } from 'next';
import {
  Cpu,
  Download,
  Flag,
  Languages,
  Lock,
  MessageSquare,
  Palette,
  Search,
  ShieldCheck,
  Smartphone,
  Thermometer,
  WifiOff,
} from 'lucide-react';
import { BrandButton, GlassCard, PageHeader } from '@/components/Glass';

export const metadata: Metadata = {
  title: 'Features',
  description:
    'Explore everything MobiMind AI includes: on-device llama.cpp inference with Arm KleidiAI, grouped model cards, resumable SHA-256 downloads, Liquid Glass UI, and built-in safety.',
};

const FEATURES = [
  {
    icon: WifiOff,
    title: 'Offline-first AI chat',
    body: 'Download a verified GGUF model once, then chat, search history, and adjust settings without mobile data or Wi-Fi. There is no cloud AI fallback.',
  },
  {
    icon: Cpu,
    title: 'llama.cpp + Arm KleidiAI',
    body: 'Runs inside a dedicated Dart isolate via FFI so scrolling stays responsive. arm64-v8a includes runtime-dispatched Arm KleidiAI v1.32.0 CPU kernels, KV-cache prefix reuse, and 16 KB ELF page-size alignment.',
  },
  {
    icon: MessageSquare,
    title: 'Full streaming chat controls',
    body: 'Live streaming replies with Stop, Regenerate, Edit & resend, Copy, GFM Markdown, syntax-highlighted code blocks, and reasoning-tag filtering (<think>) with rescue retry.',
  },
  {
    icon: Smartphone,
    title: 'Honest device fit estimates',
    body: 'Reads total/available RAM, free storage, CPU cores, ABI, and thermal state directly from Android. Correctly maps reserved 6 GB phones (~5.1–5.5 GiB usable) into the 6–8 GB tier.',
  },
  {
    icon: Download,
    title: 'Resumable, checksum-verified downloads',
    body: 'Fetches only from allowlisted huggingface.co HTTPS URLs with HTTP Range resume, pause/retry/cancel, Wi-Fi-only toggle, storage checks, and SHA-256 verification before installation.',
  },
  {
    icon: Languages,
    title: 'Grouped models & Hindi guidance',
    body: 'Quantizations are grouped under one card per model as Smaller, Balanced, and Better. Technical codes stay under Advanced details. Includes Hindi & multilingual guidance for Qwen2.5, Qwen3, and Gemma 3.',
  },
  {
    icon: Thermometer,
    title: 'Thermal & low-memory protection',
    body: 'Caps decode threads at 2 and disables blur automatically when Android reports thermal throttling, warns in chat, and unloads idle models on low-memory callbacks.',
  },
  {
    icon: Palette,
    title: 'Apple iOS-inspired Liquid Glass UI',
    body: 'Translucent pearl light mode and obsidian dark mode using Inter and Lora typography, terracotta accents, and an accessibility Reduce transparency toggle.',
  },
  {
    icon: Flag,
    title: 'In-app safety filter & reporting',
    body: 'Screens severely harmful prompts and outputs (CSAM, self-harm with crisis helplines, explosives/CBRN, malware, severe violence) and puts a Report button on every AI reply.',
  },
  {
    icon: Search,
    title: 'Local SQLite history & Discover',
    body: 'Conversations, installed model metadata, and settings live in a private Drift SQLite database. Includes a clean 2-column Discover prompt library.',
  },
  {
    icon: Lock,
    title: 'Optional Firebase account & sync',
    body: 'No account required. Sign in with Email/Password or Google only if you want cloud backup across devices. Synced chats are encrypted in transit and at rest, not end-to-end encrypted.',
  },
  {
    icon: ShieldCheck,
    title: 'Minimal permissions & zero ads',
    body: 'Only INTERNET and ACCESS_NETWORK_STATE are requested by the app. Zero ads, zero analytics SDKs, zero advertising IDs, and zero push notifications.',
  },
];

export default function FeaturesPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Features"
        title="Private AI built around Android constraints"
        description="Every feature below is implemented in MobiMind AI v1.0.0. GPU/Vulkan offload, background foreground-service downloads, voice input, PDF chat, and iOS native builds are not shipped yet."
        actions={
          <>
            <BrandButton href="/models">Explore the model catalog</BrandButton>
            <BrandButton href="/device-guide" variant="secondary">
              Check RAM tiers
            </BrandButton>
          </>
        }
      />

      <section className="mx-auto max-w-6xl px-5 sm:px-6">
        <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-3">
          {FEATURES.map(({ icon: Icon, title, body }) => (
            <GlassCard key={title}>
              <div className="inline-flex h-10 w-10 items-center justify-center rounded-2xl bg-accent-soft text-accent-strong">
                <Icon className="h-5 w-5" />
              </div>
              <h2 className="mt-4 text-lg font-semibold text-ink">{title}</h2>
              <p className="mt-2 text-sm leading-6 text-ink-secondary">{body}</p>
            </GlassCard>
          ))}
        </div>

        <GlassCard className="mt-10 p-6 sm:p-8">
          <h2 className="font-serif text-2xl font-semibold text-ink">
            Honest limitations in v1.0.0
          </h2>
          <ul className="mt-4 list-disc space-y-2 pl-5 text-sm leading-6 text-ink-secondary">
            <li>Inference runs on CPU only; Vulkan, OpenCL, and Metal GPU offload are disabled.</li>
            <li>Downloads run while the app is open; if Android terminates the app, tasks pause and resume from their partial offset next launch.</li>
            <li>iOS project configuration exists in the repository, but the native iOS binary is not available yet.</li>
            <li>Small quantized models are less capable than large cloud models and can make mistakes — always verify important answers.</li>
          </ul>
        </GlassCard>
      </section>
    </div>
  );
}
