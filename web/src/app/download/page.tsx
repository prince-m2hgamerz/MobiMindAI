import type { Metadata } from 'next';
import { ArrowRight, CheckCircle2, Clock, Download, ExternalLink, ShieldCheck } from 'lucide-react';
import { CopyButton } from '@/components/CopyButton';
import { BadgeNew, BrandButton, PageHeader, RelatedMeta } from '@/components/Glass';
import { Reveal, RuleDraw } from '@/components/Motion';
import {
  APK_CERT_SHA1,
  APK_CERT_SHA256,
  APK_FILE_NAME,
  APK_SHA256,
  APK_SIZE_LABEL,
  APP_ID,
  APP_VERSION,
  BUILD_NUMBER,
  GITHUB_APK_URL,
  GITHUB_RELEASE_PAGE,
} from '@/lib/site';

export const metadata: Metadata = {
  title: 'Download',
  description:
    'Download the official signed MobiMind AI v1.0.0 Android APK from GitHub Releases with SHA-256 verification. Coming soon on Google Play. iOS is not available yet.',
};

export default function DownloadPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow={`Release · v${APP_VERSION}`}
        title="Download"
        statementLead={`Android v${APP_VERSION}`}
        statementRest="direct APK via GitHub Releases."
        description="Google Play pending. iOS not available yet."
        actions={
          <>
            <a href={GITHUB_APK_URL} className="btn-primary group">
              <Download className="h-4 w-4" />
              Download APK ({APK_SIZE_LABEL})
            </a>
            <a
              href={GITHUB_RELEASE_PAGE}
              target="_blank"
              rel="noopener noreferrer"
              className="btn-secondary group"
            >
              GitHub release
              <ExternalLink className="arrow-shift h-3.5 w-3.5" />
            </a>
          </>
        }
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <div className="grid gap-6 lg:grid-cols-2">
          <Reveal className="h-full">
            <article className="paper-card card-interactive flex h-full flex-col justify-between p-8">
              <div>
                <div className="flex items-center justify-between gap-3">
                  <RelatedMeta label="Android · APK" />
                  <BadgeNew>v{APP_VERSION}</BadgeNew>
                </div>
                <h2 className="mt-5 font-sans text-[26px] font-bold leading-[31px] text-ink">
                  Android
                </h2>

                <div className="mt-5">
                  {[
                    ['File', APK_FILE_NAME],
                    ['Package', APP_ID],
                    ['Version', `${APP_VERSION} (${BUILD_NUMBER})`],
                    ['Size', APK_SIZE_LABEL],
                    ['OS', 'Android 7.0+ (API 24–36)'],
                    ['ABI', 'arm64-v8a · x86_64'],
                  ].map(([label, value]) => (
                    <div
                      key={label}
                      className="flex flex-wrap items-center justify-between gap-2 border-t border-hairline py-2.5 text-[14px]"
                    >
                      <span className="text-ink-muted">{label}</span>
                      <span className="code-chip">{value}</span>
                    </div>
                  ))}
                </div>

                <ul className="mt-4 space-y-1.5 text-[13px] text-ink-muted">
                  <li className="flex items-center gap-2">
                    <CheckCircle2 className="h-3.5 w-3.5 shrink-0 text-success" />
                    16 KB page-size aligned
                  </li>
                  <li className="flex items-center gap-2">
                    <CheckCircle2 className="h-3.5 w-3.5 shrink-0 text-success" />
                    Arm KleidiAI on arm64-v8a
                  </li>
                </ul>
              </div>

              <div className="mt-7 space-y-2.5">
                <a href={GITHUB_APK_URL} className="btn-primary w-full">
                  <Download className="h-4 w-4" />
                  Download {APK_FILE_NAME}
                </a>
                <button
                  type="button"
                  disabled
                  aria-disabled="true"
                  className="btn-wide cursor-not-allowed opacity-70"
                >
                  <span className="inline-flex items-center gap-2">
                    <Clock className="h-4 w-4" />
                    Coming soon on Google Play
                  </span>
                  <span className="mono-label">Pending</span>
                </button>
              </div>
            </article>
          </Reveal>

          <Reveal delay={90} className="h-full">
            <article className="paper-card card-interactive flex h-full flex-col justify-between p-8">
              <div>
                <RelatedMeta label="iOS" trailing="UNAVAILABLE" />
                <h2 className="mt-5 font-sans text-[26px] font-bold leading-[31px] text-ink">
                  iOS
                </h2>
                <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
                  Not available yet. Native{' '}
                  <code className="code-chip">llama.cpp</code> compilation and
                  Sign in with Apple are pending.
                </p>
              </div>

              <div className="mt-8 flex flex-wrap gap-3">
                <BrandButton href="/device-guide" variant="secondary">
                  RAM guide
                  <ArrowRight className="arrow-shift h-4 w-4" />
                </BrandButton>
                <BrandButton href="/models" variant="secondary">
                  Models
                </BrandButton>
              </div>
            </article>
          </Reveal>
        </div>

        <Reveal>
          <section aria-labelledby="verify-heading">
            <RuleDraw className="mb-8" />
            <div className="flex flex-wrap items-center justify-between gap-4">
              <div className="flex items-center gap-2.5">
                <ShieldCheck className="h-5 w-5 text-ink" />
                <h2
                  id="verify-heading"
                  className="font-sans text-[21px] font-bold text-ink"
                >
                  Verify checksum
                </h2>
              </div>
              <CopyButton value={APK_SHA256} label="Copy SHA-256" />
            </div>

            <div className="mt-5 border-b border-hairline">
              {[
                { label: 'APK SHA-256', value: APK_SHA256 },
                { label: 'Cert SHA-1', value: APK_CERT_SHA1 },
                { label: 'Cert SHA-256', value: APK_CERT_SHA256 },
              ].map((row) => (
                <div
                  key={row.label}
                  className="ruled-hover grid gap-1.5 py-3.5 sm:grid-cols-12 sm:items-center"
                >
                  <span className="mono-label text-ink-muted sm:col-span-3">
                    {row.label}
                  </span>
                  <code className="break-all font-mono text-[12px] leading-[18px] text-ink sm:col-span-9">
                    {row.value}
                  </code>
                </div>
              ))}
            </div>
          </section>
        </Reveal>
      </section>
    </div>
  );
}
