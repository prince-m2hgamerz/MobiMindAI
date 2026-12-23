import type { Metadata } from 'next';
import { ArrowRight, CheckCircle2, Clock, Download, ExternalLink, ShieldCheck } from 'lucide-react';
import { CopyButton } from '@/components/CopyButton';
import { BadgeNew, BrandButton, PageHeader, RelatedMeta } from '@/components/Glass';
import {
  APK_CERT_SHA1,
  APK_CERT_SHA256,
  APK_FILE_NAME,
  APK_SHA256,
  APK_SIZE_BYTES,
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
        eyebrow="Release · v1.0.0"
        title="Download MobiMind AI"
        statementLead="Android v1.0.0"
        statementRest="is available directly via signed GitHub Release APK while Google Play review is pending. iOS is not available yet."
        description="Verify the SHA-256 checksum after downloading to confirm your APK matches the exact signed build published by M2H Web Solution."
        actions={
          <>
            <a href={GITHUB_APK_URL} className="btn-primary">
              <Download className="h-4 w-4" />
              Download APK ({APK_SIZE_LABEL})
            </a>
            <a
              href={GITHUB_RELEASE_PAGE}
              target="_blank"
              rel="noopener noreferrer"
              className="btn-secondary"
            >
              View GitHub release
              <ExternalLink className="h-3.5 w-3.5" />
            </a>
          </>
        }
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        {/* Two-column platform cards */}
        <div className="grid gap-6 lg:grid-cols-2">
          {/* Android card */}
          <article className="paper-card flex flex-col justify-between p-8">
            <div>
              <div className="flex items-center justify-between gap-3">
                <RelatedMeta label="Android · Signed APK" />
                <BadgeNew>v{APP_VERSION}</BadgeNew>
              </div>
              <h2 className="mt-6 font-sans text-[26px] font-bold leading-[31px] text-ink">
                Android
              </h2>
              <p className="mt-2 font-serif text-[17px] leading-[25.5px] text-ink-muted">
                Direct release APK hosted on GitHub Releases. Google Play
                listing is coming soon.
              </p>

              <div className="mt-6">
                {[
                  ['File name', APK_FILE_NAME],
                  ['Package ID', APP_ID],
                  ['Version', `${APP_VERSION} (build ${BUILD_NUMBER})`],
                  ['File size', `${APK_SIZE_LABEL} (${APK_SIZE_BYTES.toLocaleString()} bytes)`],
                  ['Minimum OS', 'Android 7.0 (API 24) · targets API 36'],
                  ['Architectures', 'arm64-v8a (recommended) · x86_64'],
                ].map(([label, value]) => (
                  <div
                    key={label}
                    className="flex flex-wrap items-center justify-between gap-2 border-t border-hairline py-3 text-[15px]"
                  >
                    <span className="text-ink-muted">{label}</span>
                    <span className="code-chip">{value}</span>
                  </div>
                ))}
              </div>

              <ul className="mt-5 space-y-2 text-[14px] leading-[21px] text-ink-muted">
                <li className="flex items-start gap-2">
                  <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-success" />
                  16 KB ELF page-size aligned for Android 15 / 16 devices
                </li>
                <li className="flex items-start gap-2">
                  <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-success" />
                  Arm KleidiAI CPU kernels enabled on arm64-v8a
                </li>
                <li className="flex items-start gap-2">
                  <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-success" />
                  Model weights download separately over HTTPS from huggingface.co
                </li>
              </ul>
            </div>

            <div className="mt-8 space-y-3">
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

          {/* iOS card */}
          <article className="paper-card flex flex-col justify-between p-8">
            <div>
              <RelatedMeta label="iOS · Roadmap" trailing="UNAVAILABLE" />
              <h2 className="mt-6 font-sans text-[26px] font-bold leading-[31px] text-ink">
                iOS
              </h2>
              <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
                iOS is <strong className="font-semibold text-ink">not available yet</strong>.
                Project configuration and Firebase setup exist in the
                repository, but the native{' '}
                <code className="code-chip">llama.cpp</code> library has not
                been compiled or verified on iOS, and App Store requirements
                such as Sign in with Apple are not implemented yet.
              </p>

              <div className="mt-6 border-t border-hairline pt-5">
                <p className="mono-label text-ink-muted">What you can do right now</p>
                <p className="mt-2 text-[15px] leading-[22px] text-ink-muted">
                  Review our RAM compatibility calculator and browse the 39
                  verified GGUF model files supported on Android.
                </p>
              </div>
            </div>

            <div className="mt-8 flex flex-wrap gap-3">
              <BrandButton href="/device-guide" variant="secondary">
                Check RAM tiers
                <ArrowRight className="h-4 w-4" />
              </BrandButton>
              <BrandButton href="/models" variant="secondary">
                Model catalog
              </BrandButton>
            </div>
          </article>
        </div>

        {/* Integrity & SHA-256 verification block */}
        <section className="border-t border-hairline pt-10" aria-labelledby="verify-heading">
          <div className="flex flex-wrap items-center justify-between gap-4">
            <div className="flex items-center gap-2.5">
              <ShieldCheck className="h-5 w-5 text-ink" />
              <h2
                id="verify-heading"
                className="font-sans text-[21px] font-bold leading-[27px] text-ink"
              >
                Verify your download
              </h2>
            </div>
            <CopyButton value={APK_SHA256} label="Copy SHA-256" />
          </div>

          <p className="mt-3 max-w-[680px] text-[15px] leading-[22px] text-ink-muted">
            Only install APKs downloaded from our official GitHub Releases page
            or, once live, our official Google Play listing by M2H Web Solution.
          </p>

          <div className="mt-6 border-b border-hairline">
            {[
              { label: 'APK SHA-256', value: APK_SHA256 },
              { label: 'Signing cert SHA-1', value: APK_CERT_SHA1 },
              { label: 'Signing cert SHA-256', value: APK_CERT_SHA256 },
            ].map((row) => (
              <div
                key={row.label}
                className="grid gap-2 border-t border-hairline py-4 sm:grid-cols-12 sm:items-center"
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

          <div className="mt-6 paper-card p-6">
            <p className="mono-label text-ink-muted">How to install the APK on Android</p>
            <ol className="mt-3 list-decimal space-y-1.5 pl-5 text-[15px] leading-[22px] text-ink-muted">
              <li>Download <code className="code-chip">{APK_FILE_NAME}</code> from the button above.</li>
              <li>Optionally verify the SHA-256 checksum matches the hash listed above.</li>
              <li>Open the file on your Android phone and allow “Install unknown apps” for your browser if prompted.</li>
              <li>After installation, open MobiMind AI and download one verified model from the Models tab.</li>
            </ol>
          </div>
        </section>
      </section>
    </div>
  );
}
