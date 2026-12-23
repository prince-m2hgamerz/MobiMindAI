import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import {
  ArrowRight,
  Cpu,
  Download,
  Flag,
  Layers,
  Lock,
  ShieldCheck,
  Smartphone,
  WifiOff,
} from 'lucide-react';
import { BrandButton, GlassCard, Pill } from '@/components/Glass';
import { catalogModels, getFamilies, getGroupedModels } from '@/lib/catalog';

export const metadata: Metadata = {
  title: 'MobiMind AI — Offline AI Chat on Your Phone',
  description:
    'Run open-weight GGUF AI models locally on Android with llama.cpp, SHA-256 verified downloads, and optional Firebase sync. Zero cloud AI fallback.',
};

const SCREENSHOT_SLOTS = [
  { label: 'Home & New Chat', note: 'Hero screen and recommended first model card' },
  { label: 'Active Chat', note: 'Streaming Markdown reply with Stop & Report button' },
  { label: 'AI Models', note: 'Grouped cards with Smaller / Balanced / Better chips' },
  { label: 'Discover', note: '2-column prompt library in Liquid Glass' },
  { label: 'Device Compatibility', note: 'RAM tier, budgets, and measured tok/s' },
];

export default function HomePage() {
  const baseCount = getGroupedModels().length;
  const familyCount = getFamilies().length;

  return (
    <div className="space-y-20 pb-8">
      {/* Hero */}
      <section className="mx-auto max-w-6xl px-5 pt-28 sm:px-6 sm:pt-36">
        <div className="mx-auto max-w-3xl text-center">
          <Pill tone="accent">Android · Offline-first · Open-weight GGUF</Pill>
          <h1 className="mt-5 font-serif text-4xl font-semibold leading-[1.08] tracking-tight text-ink sm:text-6xl">
            Download your AI once.
            <br />
            Chat anywhere.
          </h1>
          <p className="mx-auto mt-5 max-w-2xl text-base leading-7 text-ink-secondary sm:text-lg">
            MobiMind AI runs open-weight language models directly on your phone using{' '}
            <strong className="font-semibold text-ink">llama.cpp</strong>. No API keys, no ads,
            no trackers, and no cloud AI fallback. iOS is not available yet.
          </p>
          <div className="mt-8 flex flex-wrap items-center justify-center gap-3">
            <BrandButton href="/download">
              <Download className="h-4 w-4" />
              Coming soon on Google Play
            </BrandButton>
            <BrandButton href="/models" variant="secondary">
              Browse {catalogModels.length} verified models
              <ArrowRight className="h-4 w-4" />
            </BrandButton>
          </div>
          <p className="mt-4 text-xs text-ink-tertiary">
            Chats run locally on your device. Optional cloud sync and content reports use Firebase;
            synced chats are not end-to-end encrypted.
          </p>
        </div>

        <div className="mx-auto mt-12 max-w-4xl overflow-hidden rounded-[2rem] border border-border shadow-xl">
          <Image
            src="/brand/feature-graphic.png"
            alt="MobiMind AI feature graphic showing the terracotta emblem, tagline, and offline trust badges"
            width={1024}
            height={500}
            className="h-auto w-full"
            priority
          />
        </div>
      </section>

      {/* Honest Snapshot */}
      <section className="mx-auto max-w-6xl px-5 sm:px-6" aria-label="Catalog highlights">
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {[
            { value: `${catalogModels.length}`, label: 'Verified GGUF files', sub: `${baseCount} base models · ${familyCount} families` },
            { value: '100%', label: 'On-device inference', sub: 'No cloud AI fallback' },
            { value: 'SHA-256', label: 'Checksum verified', sub: 'HTTPS huggingface.co only' },
            { value: '0', label: 'Ads or analytics SDKs', sub: 'No tracking identifiers' },
          ].map((item) => (
            <GlassCard key={item.label} className="p-5">
              <p className="font-mono text-2xl font-semibold text-accent-strong">{item.value}</p>
              <p className="mt-1 text-sm font-semibold text-ink">{item.label}</p>
              <p className="mt-0.5 text-xs text-ink-tertiary">{item.sub}</p>
            </GlassCard>
          ))}
        </div>
      </section>

      {/* Key features */}
      <section className="mx-auto max-w-6xl px-5 sm:px-6">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <Pill tone="accent">Key features</Pill>
            <h2 className="mt-3 font-serif text-3xl font-semibold text-ink sm:text-4xl">
              Built for real phones, honestly designed
            </h2>
          </div>
          <Link href="/features" className="inline-flex items-center gap-1.5 text-sm font-semibold text-accent-strong hover:underline">
            Explore all features <ArrowRight className="h-4 w-4" />
          </Link>
        </div>

        <div className="mt-8 grid gap-4 md:grid-cols-2 lg:grid-cols-3">
          {[
            {
              icon: WifiOff,
              title: 'Works offline after download',
              body: 'Once a GGUF file is verified and installed, chatting, history, and settings work with mobile data turned off.',
            },
            {
              icon: Cpu,
              title: 'Arm KleidiAI CPU engine',
              body: 'Vendored llama.cpp runs in a background Dart isolate with Arm KleidiAI kernels on arm64-v8a and KV-cache prefix reuse.',
            },
            {
              icon: Smartphone,
              title: 'Honest RAM fit estimates',
              body: 'Reads total and available Android RAM (including reserved 6 GB tiers) and recommends models that fit safely.',
            },
            {
              icon: ShieldCheck,
              title: 'Verified resumable downloads',
              body: 'HTTP Range resume, pause/cancel, optional Wi-Fi-only mode, free-space checks, and strict SHA-256 verification.',
            },
            {
              icon: Flag,
              title: 'Built-in AI safety & reporting',
              body: 'Deterministic safety filter blocks severely harmful prompts/outputs; every AI reply includes an in-app Report button.',
            },
            {
              icon: Lock,
              title: 'Optional Firebase sync',
              body: 'Use the app with no account. Sign in only if you want chat backup across devices (not end-to-end encrypted).',
            },
          ].map(({ icon: Icon, title, body }) => (
            <GlassCard key={title}>
              <div className="inline-flex h-10 w-10 items-center justify-center rounded-2xl bg-accent-soft text-accent-strong">
                <Icon className="h-5 w-5" />
              </div>
              <h3 className="mt-4 text-lg font-semibold text-ink">{title}</h3>
              <p className="mt-2 text-sm leading-6 text-ink-secondary">{body}</p>
            </GlassCard>
          ))}
        </div>
      </section>

      {/* How it works */}
      <section className="mx-auto max-w-6xl px-5 sm:px-6">
        <Pill tone="accent">How it works</Pill>
        <h2 className="mt-3 font-serif text-3xl font-semibold text-ink sm:text-4xl">
          Three simple steps to private offline chat
        </h2>
        <div className="mt-8 grid gap-4 md:grid-cols-3">
          {[
            {
              step: '01',
              title: 'Check your device',
              body: 'MobiMind reads your phone’s RAM, storage, and CPU cores to label each model as Runs well, May run, or Not recommended.',
            },
            {
              step: '02',
              title: 'Download one model once',
              body: 'Pick Smaller, Balanced, or Better under any model card. Files come from huggingface.co over HTTPS and are SHA-256 verified.',
            },
            {
              step: '03',
              title: 'Chat offline anytime',
              body: 'Stream Markdown replies with Stop, Regenerate, Edit & resend, and a Report response button on every AI reply.',
            },
          ].map((item) => (
            <GlassCard key={item.step}>
              <span className="font-mono text-sm font-semibold text-accent-strong">
                STEP {item.step}
              </span>
              <h3 className="mt-2 text-lg font-semibold text-ink">{item.title}</h3>
              <p className="mt-2 text-sm leading-6 text-ink-secondary">{item.body}</p>
            </GlassCard>
          ))}
        </div>
      </section>

      {/* Screenshots section (honest, no fabricated UI mockups) */}
      <section className="mx-auto max-w-6xl px-5 sm:px-6">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <Pill tone="accent">App screenshots</Pill>
            <h2 className="mt-3 font-serif text-3xl font-semibold text-ink sm:text-4xl">
              Real captures pending upload
            </h2>
            <p className="mt-2 max-w-2xl text-sm leading-6 text-ink-secondary">
              We do not publish fabricated mockups or unredacted personal screenshots. Below are the
              reserved slots for verified Android captures from the release build.
            </p>
          </div>
          <Link href="/support" className="inline-flex items-center gap-1.5 text-sm font-semibold text-accent-strong hover:underline">
            Questions? Contact support <ArrowRight className="h-4 w-4" />
          </Link>
        </div>

        <div className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-5">
          {SCREENSHOT_SLOTS.map((slot) => (
            <GlassCard
              key={slot.label}
              className="flex aspect-[9/16] flex-col items-center justify-center border-dashed p-5 text-center"
            >
              <div className="inline-flex h-12 w-12 items-center justify-center rounded-2xl bg-accent-soft text-accent-strong">
                <Layers className="h-5 w-5" />
              </div>
              <p className="mt-4 text-sm font-semibold text-ink">{slot.label}</p>
              <p className="mt-1 text-xs leading-5 text-ink-tertiary">{slot.note}</p>
              <span className="mt-4 rounded-full border border-border bg-surface-alt px-2.5 py-0.5 text-[11px] font-medium text-ink-secondary">
                Screenshot pending
              </span>
            </GlassCard>
          ))}
        </div>
      </section>
    </div>
  );
}
