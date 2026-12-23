import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import { ArrowRight, Download } from 'lucide-react';
import { BadgeNew, RelatedMeta } from '@/components/Glass';
import { catalogModels, getFamilies, getGroupedModels } from '@/lib/catalog';
import {
  APK_SIZE_LABEL,
  APP_VERSION,
  GITHUB_APK_URL,
  GITHUB_RELEASE_PAGE,
  KLEIDIAI_VERSION,
} from '@/lib/site';

export const metadata: Metadata = {
  title: 'MobiMind AI — Offline AI Chat on Your Phone',
  description:
    'Run open-weight GGUF AI models locally on Android with llama.cpp, SHA-256 verified downloads, and optional Firebase sync. Zero cloud AI fallback.',
};

const APP_SCREENSHOTS = [
  {
    src: '/screenshots/home.jpg',
    index: '01 / 05',
    category: 'Home',
    alt: 'MobiMind AI Home screen showing the active Gemma 3 model switcher, greeting, composer, and quick prompt pills',
    title: 'Home & new chat',
    note: 'Model switcher, calm greeting, and local composer.',
  },
  {
    src: '/screenshots/chat.jpg',
    index: '02 / 05',
    category: 'Inference',
    alt: 'MobiMind AI active chat screen running Gemma 3 1B IT on-device with a drafted email, copy, regenerate, report icons, and token speed stats',
    title: 'Active chat',
    note: 'On-device reply with report flag and live tok/s.',
  },
  {
    src: '/screenshots/models.jpg',
    index: '03 / 05',
    category: 'Catalog',
    alt: 'MobiMind AI Models screen showing grouped Qwen2.5 1.5B and Qwen3 1.7B cards with Smaller, Balanced, Better chips and Hindi multilingual badges',
    title: 'AI models',
    note: 'Grouped variants with Hindi language labels.',
  },
  {
    src: '/screenshots/discover.jpg',
    index: '04 / 05',
    category: 'Prompts',
    alt: 'MobiMind AI Discover screen showing a left-aligned 2-column grid of prompt idea cards with category filters',
    title: 'Discover',
    note: 'Left-aligned two-column prompt library.',
  },
  {
    src: '/screenshots/history.jpg',
    index: '05 / 05',
    category: 'Storage',
    alt: 'MobiMind AI Chat History screen showing conversations grouped under Today with search and Clear all control',
    title: 'Chat history',
    note: 'Date-grouped local and optional backup history.',
  },
];

const LIMITATIONS = [
  {
    title: 'CPU-only inference.',
    body: 'Vulkan, OpenCL, and Metal GPU offload are disabled in v1.0.0. Generation speed depends on phone CPU cores and thermal headroom.',
  },
  {
    title: 'Foreground downloads.',
    body: 'Model files download while the app is open. If Android terminates the app, tasks pause cleanly and resume from the partial file.',
  },
  {
    title: 'Not end-to-end encrypted.',
    body: 'Optional Firebase cloud sync is encrypted in transit (TLS) and at rest by Google Cloud, not end-to-end encrypted. Keep sync off for strictly local storage.',
  },
  {
    title: 'iOS not available yet.',
    body: 'MobiMind AI currently ships for Android only. Native iOS compilation and Sign in with Apple are not implemented yet.',
  },
];

export default function HomePage() {
  const baseCount = getGroupedModels().length;
  const familyCount = getFamilies().length;

  return (
    <div className="pb-4">
      {/* 1. Hero statement — bold sans lead flowing seamlessly into Source Serif 4 */}
      <section className="mx-auto max-w-[1280px] px-5 pt-12 pb-12 sm:px-10 sm:pt-16 sm:pb-16 lg:px-20 lg:pt-20 lg:pb-20">
        <div className="max-w-4xl">
          <div className="mb-6 flex flex-wrap items-center gap-3">
            <BadgeNew>v{APP_VERSION}</BadgeNew>
            <span className="mono-label text-ink-muted">
              Android · Offline-first · Open-weight GGUF
            </span>
          </div>
          <h1 className="text-[30px] leading-[1.24] tracking-[-0.01em] text-ink sm:text-[38px] lg:text-[41px] lg:leading-[51px]">
            <span className="font-sans font-semibold">MobiMind AI</span>{' '}
            <span className="font-serif font-normal">
              runs open-weight language models directly on your Android
              phone—private by default, verified by SHA-256 checksum, and built
              without ads, trackers, or cloud AI fallback.
            </span>
          </h1>
          <div className="mt-8 flex flex-wrap items-center gap-3">
            <Link href="/download" className="btn-primary">
              <Download className="h-4 w-4" />
              Download APK ({APK_SIZE_LABEL})
            </Link>
            <Link href="/models" className="btn-secondary">
              Browse {catalogModels.length} models
              <ArrowRight className="h-4 w-4" />
            </Link>
          </div>
          <p className="mt-5 max-w-2xl text-[13px] leading-[20px] tracking-[0.01em] text-ink-muted">
            Chats run locally on your device. Optional cloud sync and content
            reports use Firebase; synced chats are not end-to-end encrypted. iOS
            is not available yet.
          </p>
        </div>
      </section>

      {/* 2. Full-width dark media-hero band */}
      <section className="bg-[#141413] text-[#faf9f5]">
        <div className="mx-auto max-w-[1280px] px-5 py-20 sm:px-10 sm:py-28 lg:px-20 lg:py-32">
          <div className="mx-auto max-w-4xl text-center">
            <p className="mono-label text-[#b0aea5]">
              Android APK v{APP_VERSION} · Google Play listing pending
            </p>
            <h2 className="mt-6 font-serif text-[44px] font-medium leading-[1.0] tracking-[-0.01em] text-[#faf9f5] sm:text-[64px] lg:text-[80px]">
              <span className="block sm:-translate-x-4">Download once.</span>
              <span className="mt-1 block sm:translate-x-6">Chat anywhere.</span>
            </h2>
            <p className="mx-auto mt-7 max-w-[540px] font-serif text-[19px] font-normal leading-[29px] text-[#b0aea5] sm:text-[21px] sm:leading-[31px]">
              Powered by vendored <span className="text-[#faf9f5]">llama.cpp</span>{' '}
              with runtime-dispatched Arm KleidiAI {KLEIDIAI_VERSION} kernels on{' '}
              <span className="font-mono text-[16px] text-[#faf9f5]">arm64-v8a</span>.
            </p>
            <div className="mt-9 flex flex-wrap items-center justify-center gap-3">
              <a
                href={GITHUB_APK_URL}
                className="btn-light"
              >
                <Download className="h-4 w-4" />
                Direct APK · {APK_SIZE_LABEL}
              </a>
              <a
                href={GITHUB_RELEASE_PAGE}
                target="_blank"
                rel="noopener noreferrer"
                className="btn-graphite"
              >
                Release notes
                <ArrowRight className="h-4 w-4" />
              </a>
            </div>
          </div>

          <div className="mt-16 grid gap-6 border-t border-[#3d3d3a] pt-8 sm:grid-cols-2 lg:grid-cols-4">
            {[
              { value: `${catalogModels.length}`, label: 'Verified GGUF files' },
              { value: `${baseCount}`, label: `Base models · ${familyCount} families` },
              { value: 'SHA-256', label: 'Checksum verified downloads' },
              { value: '0', label: 'Ads or tracking SDKs' },
            ].map((item) => (
              <div key={item.label}>
                <p className="font-mono text-[22px] font-normal text-[#faf9f5]">
                  {item.value}
                </p>
                <p className="mono-label mt-1 text-[#87867f]">{item.label}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* 3. Three flat oat announcement cards */}
      <section className="mx-auto max-w-[1280px] px-5 py-20 sm:px-10 lg:px-20 lg:py-24">
        <div className="grid gap-6 lg:grid-cols-3">
          {/* Card 1 */}
          <article className="paper-card flex flex-col justify-between p-8">
            <div>
              <RelatedMeta label="Engine" trailing="CPU" />
              <h3 className="mt-6 font-sans text-[21px] font-bold leading-[27px] text-ink">
                On-device inference
              </h3>
              <p className="mt-2.5 text-[15px] leading-[22px] text-ink-muted">
                Runs in a dedicated Dart isolate via FFI so scrolling stays
                smooth, with KV-cache prefix reuse and automatic thermal
                throttling protection.
              </p>
              <div className="mt-7">
                <div className="flex h-[51px] items-center justify-between border-t border-hairline px-0.5 text-[15px] text-ink">
                  <span>Runtime</span>
                  <span className="font-mono text-[13px] text-ink-muted">
                    llama.cpp
                  </span>
                </div>
                <div className="flex h-[51px] items-center justify-between border-t border-hairline px-0.5 text-[15px] text-ink">
                  <span>Kernels</span>
                  <span className="font-mono text-[13px] text-ink-muted">
                    KleidiAI {KLEIDIAI_VERSION}
                  </span>
                </div>
              </div>
            </div>
            <Link href="/features" className="btn-wide mt-6">
              <span>Explore features</span>
              <ArrowRight className="h-4 w-4 shrink-0" />
            </Link>
          </article>

          {/* Card 2 */}
          <article className="paper-card flex flex-col justify-between p-8">
            <div>
              <RelatedMeta label="Catalog" trailing={`${catalogModels.length} FILES`} />
              <h3 className="mt-6 font-sans text-[21px] font-bold leading-[27px] text-ink">
                Verified model library
              </h3>
              <p className="mt-2.5 text-[15px] leading-[22px] text-ink-muted">
                Quantizations are grouped under one card per model as Smaller,
                Balanced, and Better—with Hindi badges and conservative RAM fit
                estimates.
              </p>
              <div className="mt-7">
                <div className="flex h-[51px] items-center justify-between border-t border-hairline px-0.5 text-[15px] text-ink">
                  <span>Base models</span>
                  <span className="font-mono text-[13px] text-ink-muted">
                    {baseCount} across {familyCount} families
                  </span>
                </div>
                <div className="flex h-[51px] items-center justify-between border-t border-hairline px-0.5 text-[15px] text-ink">
                  <span>Download host</span>
                  <span className="font-mono text-[13px] text-ink-muted">
                    huggingface.co
                  </span>
                </div>
              </div>
            </div>
            <Link href="/models" className="btn-wide mt-6">
              <span>Browse catalog</span>
              <ArrowRight className="h-4 w-4 shrink-0" />
            </Link>
          </article>

          {/* Card 3 */}
          <article className="paper-card flex flex-col justify-between p-8">
            <div>
              <RelatedMeta label="Safety & privacy" trailing="LOCAL" />
              <h3 className="mt-6 font-sans text-[21px] font-bold leading-[27px] text-ink">
                Safeguards & optional sync
              </h3>
              <p className="mt-2.5 text-[15px] leading-[22px] text-ink-muted">
                Every AI reply carries a Report button backed by write-only
                Firestore rules. Cloud backup is strictly optional and clearly
                labeled as not end-to-end encrypted.
              </p>
              <div className="mt-7">
                <div className="flex h-[51px] items-center justify-between border-t border-hairline px-0.5 text-[15px] text-ink">
                  <span>Account required</span>
                  <span className="font-mono text-[13px] text-ink-muted">
                    No
                  </span>
                </div>
                <div className="flex h-[51px] items-center justify-between border-t border-hairline px-0.5 text-[15px] text-ink">
                  <span>Permissions</span>
                  <span className="font-mono text-[13px] text-ink-muted">
                    Internet, Network
                  </span>
                </div>
              </div>
            </div>
            <Link href="/safety" className="btn-wide mt-6">
              <span>Safety & reporting</span>
              <ArrowRight className="h-4 w-4 shrink-0" />
            </Link>
          </article>
        </div>
      </section>

      {/* 4. Real Android screenshots — unboxed 4px tiles carrying the warmth & color */}
      <section
        className="mx-auto max-w-[1280px] px-5 pb-20 sm:px-10 lg:px-20 lg:pb-24"
        aria-labelledby="screenshots-heading"
      >
        <div className="flex flex-wrap items-end justify-between gap-4 border-b border-hairline pb-6">
          <div>
            <p className="mono-label text-ink-muted">05 captures · Real Android device</p>
            <h2
              id="screenshots-heading"
              className="mt-2 font-sans text-[26px] font-bold leading-[31px] text-ink sm:text-[33px] sm:leading-[37px]"
            >
              Inside MobiMind AI v{APP_VERSION}
            </h2>
          </div>
          <Link href="/download" className="btn-small">
            Release details
            <ArrowRight className="h-3.5 w-3.5" />
          </Link>
        </div>

        <p className="mt-5 max-w-[632px] font-serif text-[17px] leading-[25.5px] text-ink-muted">
          Actual light-mode screenshots running Gemma 3 1B IT locally on
          Android. Swipe horizontally on smaller screens to inspect all five
          views.
        </p>

        <div className="-mx-5 mt-8 flex snap-x snap-mandatory gap-5 overflow-x-auto px-5 pb-3 sm:mx-0 sm:grid sm:grid-cols-2 sm:overflow-visible sm:px-0 md:grid-cols-3 lg:grid-cols-5">
          {APP_SCREENSHOTS.map((shot) => (
            <figure
              key={shot.src}
              className="flex w-[72vw] max-w-[248px] shrink-0 snap-center flex-col sm:w-auto sm:max-w-none"
            >
              <RelatedMeta label={shot.category} trailing={shot.index} />
              <div className="mt-3 overflow-hidden rounded-[4px] border border-hairline bg-surface-card">
                <Image
                  src={shot.src}
                  alt={shot.alt}
                  width={576}
                  height={1280}
                  className="h-auto w-full object-cover"
                  loading="lazy"
                />
              </div>
              <figcaption className="mt-3">
                <p className="font-sans text-[16px] font-bold leading-[21px] text-ink">
                  {shot.title}
                </p>
                <p className="mt-1 text-[13px] leading-[20px] tracking-[0.01em] text-ink-muted">
                  {shot.note}
                </p>
              </figcaption>
            </figure>
          ))}
        </div>
      </section>

      {/* 5. Three-step ruled workflow on ivory */}
      <section className="mx-auto max-w-[1280px] px-5 pb-20 sm:px-10 lg:px-20 lg:pb-24">
        <div className="border-b border-hairline pb-5">
          <p className="mono-count text-ink">
            03 <span className="text-ink-muted">steps to run offline</span>
          </p>
        </div>
        <div className="mt-8 grid gap-8 md:grid-cols-3">
          {[
            {
              step: 'STEP 01',
              title: 'Check your phone’s RAM',
              body: 'MobiMind reads total and available memory, including reserved 6 GB tiers, and labels each model Runs well, May run, or Not recommended.',
            },
            {
              step: 'STEP 02',
              title: 'Download one model once',
              body: 'Pick Smaller, Balanced, or Better under any model card. Files stream over HTTPS from huggingface.co and are checked against SHA-256.',
            },
            {
              step: 'STEP 03',
              title: 'Chat without mobile data',
              body: 'Stream Markdown replies with Stop, Regenerate, Edit & resend, and a Report response button on every AI message.',
            },
          ].map((item) => (
            <div key={item.step} className="border-t border-hairline pt-6 md:border-t-0 md:pt-0">
              <p className="mono-label text-ink-muted">{item.step}</p>
              <h3 className="mt-2 font-sans text-[21px] font-bold leading-[27px] text-ink">
                {item.title}
              </h3>
              <p className="mt-2 font-serif text-[17px] leading-[25.5px] text-ink-muted">
                {item.body}
              </p>
            </div>
          ))}
        </div>
      </section>

      {/* 6. Dark band — honest limitations (problem-column pattern) */}
      <section className="bg-[#141413] text-[#faf9f5]">
        <div className="mx-auto max-w-[1280px] px-5 py-20 sm:px-10 lg:px-20 lg:py-24">
          <p className="mono-label text-[#b0aea5]">
            Honest limitations in v{APP_VERSION}
          </p>
          <h2 className="mt-4 max-w-2xl font-serif text-[30px] font-normal leading-[1.2] text-[#faf9f5] sm:text-[38px]">
            What works today—and what is not shipped yet.
          </h2>
          <div className="mt-12 grid gap-8 sm:grid-cols-2 lg:grid-cols-4">
            {LIMITATIONS.map((item) => (
              <div key={item.title} className="border-t border-[#3d3d3a] pt-4">
                <h3 className="font-sans text-[16px] font-bold leading-[21px] text-[#faf9f5]">
                  {item.title}
                </h3>
                <p className="mt-2.5 text-[15px] leading-[22px] text-[#87867f]">
                  {item.body}
                </p>
              </div>
            ))}
          </div>
          <div className="mt-12 flex flex-wrap items-center gap-3">
            <Link href="/device-guide" className="btn-light">
              Check RAM compatibility
            </Link>
            <Link href="/changelog" className="btn-graphite">
              Read changelog
              <ArrowRight className="h-4 w-4" />
            </Link>
          </div>
        </div>
      </section>
    </div>
  );
}
