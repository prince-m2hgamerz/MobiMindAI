import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import { ArrowRight, Download } from 'lucide-react';
import { BadgeNew, RelatedMeta } from '@/components/Glass';
import { Reveal, RuleDraw } from '@/components/Motion';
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
    alt: 'MobiMind AI Home screen with model picker and prompt composer',
    title: 'Home',
  },
  {
    src: '/screenshots/chat.jpg',
    index: '02 / 05',
    category: 'Chat',
    alt: 'MobiMind AI active chat running Gemma 3 1B IT locally',
    title: 'Chat',
  },
  {
    src: '/screenshots/models.jpg',
    index: '03 / 05',
    category: 'Catalog',
    alt: 'MobiMind AI grouped model cards with Smaller, Balanced, Better options',
    title: 'Models',
  },
  {
    src: '/screenshots/discover.jpg',
    index: '04 / 05',
    category: 'Prompts',
    alt: 'MobiMind AI two-column Discover prompt grid',
    title: 'Discover',
  },
  {
    src: '/screenshots/history.jpg',
    index: '05 / 05',
    category: 'History',
    alt: 'MobiMind AI date-grouped chat history',
    title: 'History',
  },
];

const LIMITATIONS = [
  { title: 'CPU-only.', body: 'No GPU or Vulkan offload yet.' },
  { title: 'Foreground downloads.', body: 'Pauses cleanly if Android closes the app.' },
  { title: 'Not E2EE.', body: 'Optional cloud sync uses standard TLS.' },
  { title: 'No iOS yet.', body: 'Android only in v1.0.0.' },
];

export default function HomePage() {
  const baseCount = getGroupedModels().length;
  const familyCount = getFamilies().length;

  return (
    <div className="pb-4">
      {/* 1. Hero statement — concise, calm, staggered CSS reveal */}
      <section className="mx-auto max-w-[1280px] px-5 pt-12 pb-12 sm:px-10 sm:pt-16 sm:pb-16 lg:px-20 lg:pt-20 lg:pb-20">
        <div className="max-w-3xl">
          <div
            className="hero-enter mb-5 flex flex-wrap items-center gap-3"
            style={{ animationDelay: '40ms' }}
          >
            <BadgeNew>v{APP_VERSION}</BadgeNew>
            <span className="mono-label text-ink-muted">
              Android · Offline-first
            </span>
          </div>
          <h1
            className="hero-enter text-[30px] leading-[1.24] tracking-[-0.01em] text-ink sm:text-[38px] lg:text-[41px] lg:leading-[51px]"
            style={{ animationDelay: '110ms' }}
          >
            <span className="font-sans font-semibold">MobiMind AI</span>{' '}
            <span className="font-serif font-normal">
              runs open-weight AI models directly on your phone.
            </span>
          </h1>
          <div
            className="hero-enter mt-8 flex flex-wrap items-center gap-3"
            style={{ animationDelay: '190ms' }}
          >
            <Link href="/download" className="btn-primary group">
              <Download className="h-4 w-4" />
              Download APK ({APK_SIZE_LABEL})
            </Link>
            <Link href="/models" className="btn-secondary group">
              {catalogModels.length} models
              <ArrowRight className="arrow-shift h-4 w-4" />
            </Link>
          </div>
          <p
            className="hero-enter-fade mt-5 text-[13px] text-ink-muted"
            style={{ animationDelay: '280ms' }}
          >
            No ads. Optional Firebase sync is not end-to-end encrypted. iOS not
            available yet.
          </p>
        </div>
      </section>

      {/* 2. Full-width dark hero band with masked serif display reveal */}
      <section className="bg-[#141413] text-[#faf9f5]">
        <div className="mx-auto max-w-[1280px] px-5 py-20 sm:px-10 sm:py-28 lg:px-20 lg:py-32">
          <div className="mx-auto max-w-4xl text-center">
            <p
              className="hero-enter-fade mono-label text-[#b0aea5]"
              style={{ animationDelay: '120ms' }}
            >
              llama.cpp · KleidiAI {KLEIDIAI_VERSION}
            </p>
            <h2 className="mt-5 font-serif text-[46px] font-medium leading-[1.02] tracking-[-0.01em] text-[#faf9f5] sm:text-[66px] lg:text-[80px]">
              <span className="hero-line-mask sm:-translate-x-4">
                <span className="hero-line-inner" style={{ animationDelay: '220ms' }}>
                  Download once.
                </span>
              </span>
              <span className="hero-line-mask mt-1 sm:translate-x-6">
                <span className="hero-line-inner" style={{ animationDelay: '340ms' }}>
                  Chat anywhere.
                </span>
              </span>
            </h2>
            <div
              className="hero-enter mt-9 flex flex-wrap items-center justify-center gap-3"
              style={{ animationDelay: '460ms' }}
            >
              <a href={GITHUB_APK_URL} className="btn-light group">
                <Download className="h-4 w-4" />
                Direct APK · {APK_SIZE_LABEL}
              </a>
              <a
                href={GITHUB_RELEASE_PAGE}
                target="_blank"
                rel="noopener noreferrer"
                className="btn-graphite group"
              >
                Release notes
                <ArrowRight className="arrow-shift h-4 w-4" />
              </a>
            </div>
          </div>

          <RuleDraw dark className="mt-16" delay={80} />
          <div className="mt-8 grid grid-cols-2 gap-6 lg:grid-cols-4">
            {[
              { value: `${catalogModels.length}`, label: 'GGUF files' },
              { value: `${baseCount}`, label: `${familyCount} families` },
              { value: 'SHA-256', label: 'Verified' },
              { value: '0', label: 'Ads / trackers' },
            ].map((item, idx) => (
              <Reveal key={item.label} delay={idx * 70} variant="up">
                <p className="font-mono text-[22px] font-normal text-[#faf9f5]">
                  {item.value}
                </p>
                <p className="mono-label mt-1 text-[#87867f]">{item.label}</p>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      {/* 3. Three flat oat cards — clean, minimal text + lift/border hover */}
      <section className="mx-auto max-w-[1280px] px-5 py-20 sm:px-10 lg:px-20 lg:py-24">
        <div className="grid gap-6 lg:grid-cols-3">
          {[
            {
              meta: 'Engine',
              trail: 'CPU',
              title: 'On-device',
              body: 'Private local inference in a background isolate.',
              rows: [
                ['Runtime', 'llama.cpp'],
                ['Kernels', KLEIDIAI_VERSION],
              ],
              href: '/features',
              cta: 'Features',
            },
            {
              meta: 'Catalog',
              trail: `${catalogModels.length} FILES`,
              title: 'Models',
              body: 'Grouped as Smaller, Balanced, and Better.',
              rows: [
                ['Base models', `${baseCount}`],
                ['Host', 'huggingface.co'],
              ],
              href: '/models',
              cta: 'Catalog',
            },
            {
              meta: 'Privacy',
              trail: 'LOCAL',
              title: 'Safety & sync',
              body: 'Report flag on replies. Cloud backup is optional.',
              rows: [
                ['Account', 'Optional'],
                ['E2EE', 'No'],
              ],
              href: '/safety',
              cta: 'Safety',
            },
          ].map((card, idx) => (
            <Reveal key={card.title} delay={idx * 90} className="h-full">
              <article className="paper-card card-interactive group flex h-full flex-col justify-between p-8">
                <div>
                  <RelatedMeta label={card.meta} trailing={card.trail} />
                  <h3 className="mt-6 font-sans text-[21px] font-bold leading-[27px] text-ink">
                    {card.title}
                  </h3>
                  <p className="mt-2 text-[15px] leading-[22px] text-ink-muted">
                    {card.body}
                  </p>
                  <div className="mt-6">
                    {card.rows.map(([k, v]) => (
                      <div
                        key={k}
                        className="flex h-[48px] items-center justify-between border-t border-hairline px-0.5 text-[15px] text-ink"
                      >
                        <span className="text-ink-muted">{k}</span>
                        <span className="font-mono text-[12px] text-ink">{v}</span>
                      </div>
                    ))}
                  </div>
                </div>
                <Link href={card.href} className="btn-wide mt-6">
                  <span>{card.cta}</span>
                  <ArrowRight className="arrow-shift h-4 w-4 shrink-0" />
                </Link>
              </article>
            </Reveal>
          ))}
        </div>
      </section>

      {/* 4. Real Android screenshots — crisp 4px tiles, zero clutter */}
      <section
        className="mx-auto max-w-[1280px] px-5 pb-20 sm:px-10 lg:px-20 lg:pb-24"
        aria-labelledby="screenshots-heading"
      >
        <Reveal>
          <div className="flex flex-wrap items-end justify-between gap-4 pb-5">
            <div>
              <p className="mono-label text-ink-muted">05 screens · Real Android</p>
              <h2
                id="screenshots-heading"
                className="mt-2 font-sans text-[26px] font-bold leading-[31px] text-ink sm:text-[33px] sm:leading-[37px]"
              >
                Inside v{APP_VERSION}
              </h2>
            </div>
            <Link href="/download" className="btn-small group">
              Download
              <ArrowRight className="arrow-shift h-3.5 w-3.5" />
            </Link>
          </div>
        </Reveal>
        <RuleDraw />

        <div className="-mx-5 mt-8 flex snap-x snap-mandatory gap-5 overflow-x-auto px-5 pb-3 sm:mx-0 sm:grid sm:grid-cols-2 sm:overflow-visible sm:px-0 md:grid-cols-3 lg:grid-cols-5">
          {APP_SCREENSHOTS.map((shot, idx) => (
            <Reveal key={shot.src} delay={idx * 70} className="w-[70vw] max-w-[240px] shrink-0 snap-center sm:w-auto sm:max-w-none">
              <figure className="group flex flex-col">
                <RelatedMeta label={shot.category} trailing={shot.index} />
                <div className="mt-3 overflow-hidden rounded-[4px] border border-hairline bg-surface-card transition-colors duration-300 group-hover:border-hairline-strong">
                  <Image
                    src={shot.src}
                    alt={shot.alt}
                    width={576}
                    height={1280}
                    className="shot-img h-auto w-full object-cover"
                    loading="lazy"
                  />
                </div>
                <figcaption className="mt-3 flex items-center justify-between">
                  <p className="font-sans text-[15px] font-semibold text-ink">
                    {shot.title}
                  </p>
                  <ArrowRight className="arrow-shift h-3.5 w-3.5 text-ink-muted opacity-0 transition-opacity duration-200 group-hover:opacity-100" />
                </figcaption>
              </figure>
            </Reveal>
          ))}
        </div>
      </section>

      {/* 5. Dark band — terse limitations */}
      <section className="bg-[#141413] text-[#faf9f5]">
        <div className="mx-auto max-w-[1280px] px-5 py-20 sm:px-10 lg:px-20 lg:py-24">
          <Reveal>
            <p className="mono-label text-[#b0aea5]">Limitations · v{APP_VERSION}</p>
            <h2 className="mt-3 font-serif text-[30px] font-normal leading-[1.2] text-[#faf9f5] sm:text-[38px]">
              Clear limits, no hype.
            </h2>
          </Reveal>
          <div className="mt-10 grid gap-8 sm:grid-cols-2 lg:grid-cols-4">
            {LIMITATIONS.map((item, idx) => (
              <Reveal key={item.title} delay={idx * 75}>
                <div className="ruled-hover-dark pt-4">
                  <h3 className="font-sans text-[16px] font-bold text-[#faf9f5]">
                    {item.title}
                  </h3>
                  <p className="mt-2 text-[14px] leading-[21px] text-[#87867f]">
                    {item.body}
                  </p>
                </div>
              </Reveal>
            ))}
          </div>
          <Reveal delay={200}>
            <div className="mt-12 flex flex-wrap items-center gap-3">
              <Link href="/device-guide" className="btn-light group">
                RAM guide
              </Link>
              <Link href="/changelog" className="btn-graphite group">
                Changelog
                <ArrowRight className="arrow-shift h-4 w-4" />
              </Link>
            </div>
          </Reveal>
        </div>
      </section>
    </div>
  );
}
