import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import {
  ArrowRight,
  Cpu,
  Download,
  Flag,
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

const APP_SCREENSHOTS = [
  {
    src: '/screenshots/home.jpg',
    alt: 'MobiMind AI Home screen showing the active Gemma 3 model switcher, greeting, composer, and quick prompt pills',
    label: 'Home & New Chat',
    note: 'Model picker pill, calm greeting & composer',
  },
  {
    src: '/screenshots/chat.jpg',
    alt: 'MobiMind AI active chat screen running Gemma 3 1B IT on-device with a drafted email, copy/regenerate/report icons, and token speed stats',
    label: 'Active Chat',
    note: 'On-device reply with Report flag & real tok/s',
  },
  {
    src: '/screenshots/models.jpg',
    alt: 'MobiMind AI Models screen showing grouped Qwen2.5 1.5B and Qwen3 1.7B cards with Smaller, Balanced, Better chips and Hindi multilingual badges',
    label: 'AI Models',
    note: 'Grouped variants & Hindi language badges',
  },
  {
    src: '/screenshots/discover.jpg',
    alt: 'MobiMind AI Discover screen showing a left-aligned 2-column grid of prompt idea cards with category filters',
    label: 'Discover',
    note: 'Left-aligned 2-column prompt library',
  },
  {
    src: '/screenshots/history.jpg',
    alt: 'MobiMind AI Chat History screen showing conversations grouped under Today with search and Clear all control',
    label: 'Chat History',
    note: 'Date-grouped local & backed-up history',
  },
];

export default function HomePage() {
  const baseCount = getGroupedModels().length;
  const familyCount = getFamilies().length;

  return (
    <div className="space-y-20 pb-8">
      {/* Hero */}
      <section className="mx-auto max-w-6xl px-4 pt-24 sm:px-6 sm:pt-32 lg:pt-36">
        <div className="mx-auto max-w-3xl text-center">
          <Pill tone="accent">Android · Offline-first · Open-weight GGUF</Pill>
          <h1 className="mt-5 font-serif text-[2.25rem] font-semibold leading-[1.08] tracking-tight text-ink sm:text-5xl lg:text-6xl">
            Download your AI once.
            <br />
            Chat anywhere.
          </h1>
          <p className="mx-auto mt-5 max-w-2xl text-sm leading-7 text-ink-secondary sm:text-base lg:text-lg">
            MobiMind AI runs open-weight language models directly on your phone using{' '}
            <strong className="font-semibold text-ink">llama.cpp</strong>. No API keys, no ads,
            no trackers, and no cloud AI fallback. iOS is not available yet.
          </p>
          <div className="mt-8 flex flex-col items-stretch justify-center gap-3 sm:flex-row sm:items-center">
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

      {/* Real Android Screenshots */}
      <section className="mx-auto max-w-6xl px-4 sm:px-6" aria-labelledby="screenshots-heading">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <Pill tone="accent">Real app screenshots</Pill>
            <h2 id="screenshots-heading" className="mt-3 font-serif text-2xl font-semibold text-ink sm:text-4xl">
              Captured on a real Android phone
            </h2>
            <p className="mt-2 max-w-2xl text-sm leading-6 text-ink-secondary">
              Actual Liquid Glass light-mode captures from MobiMind AI v1.0.0 running Gemma 3 1B IT
              locally on Android. Swipe horizontally on mobile to view all five screens.
            </p>
          </div>
          <Link href="/download" className="inline-flex items-center gap-1.5 text-sm font-semibold text-accent-strong hover:underline">
            Android release details <ArrowRight className="h-4 w-4" />
          </Link>
        </div>

        <div className="mt-8 -mx-4 flex snap-x snap-mandatory gap-4 overflow-x-auto px-4 pb-3 sm:mx-0 sm:grid sm:grid-cols-2 sm:overflow-visible sm:px-0 md:grid-cols-3 lg:grid-cols-5">
          {APP_SCREENSHOTS.map((shot) => (
            <figure
              key={shot.src}
              className="glass-card flex w-[76vw] max-w-[260px] shrink-0 snap-center flex-col overflow-hidden rounded-[2rem] p-2 sm:w-auto sm:max-w-none"
            >
              <div className="overflow-hidden rounded-[1.55rem] border border-border bg-bg">
                <Image
                  src={shot.src}
                  alt={shot.alt}
                  width={576}
                  height={1280}
                  className="h-auto w-full object-cover"
                  loading="lazy"
                />
              </div>
              <figcaption className="px-2 pt-3 pb-1 text-center">
                <p className="text-sm font-semibold text-ink">{shot.label}</p>
                <p className="mt-0.5 text-xs leading-4 text-ink-tertiary">{shot.note}</p>
              </figcaption>
            </figure>
          ))}
        </div>
      </section>
    </div>
  );
}
