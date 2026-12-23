import type { Metadata } from 'next';
import { ExternalLink } from 'lucide-react';
import { PageHeader } from '@/components/Glass';
import { getLicenseGroups } from '@/lib/catalog';
import { KLEIDIAI_VERSION, LLAMA_COMMIT, PUBLISHER } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Licenses & Credits',
  description:
    'Open-source engine, typography, library, and upstream model weight licenses used with MobiMind AI.',
};

export default function LicensesPage() {
  const groups = getLicenseGroups();

  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Attribution"
        title="Licenses & Credits"
        description={`MobiMind AI is proprietary software by ${PUBLISHER} built on open-source software and compatible with separately downloaded open-weight models.`}
      />

      <section className="mx-auto max-w-[1280px] space-y-14 px-5 sm:px-10 lg:px-20">
        <section>
          <div className="border-b border-hairline pb-4">
            <h2 className="font-sans text-[26px] font-bold leading-[31px] text-ink">
              Model weights (downloaded separately)
            </h2>
            <p className="mt-2 max-w-[680px] font-serif text-[17px] leading-[25.5px] text-ink-muted">
              Model files are not bundled in the APK or AAB. Users download
              unmodified GGUF weights directly from Hugging Face under each
              publisher’s license.
            </p>
          </div>

          <div className="divide-y divide-hairline border-b border-hairline">
            {groups.map((g) => (
              <div
                key={`${g.licenseName}-${g.license}`}
                className="grid gap-3 py-5 sm:grid-cols-12 sm:items-center"
              >
                <div className="sm:col-span-7">
                  <h3 className="font-sans text-[16px] font-bold text-ink">
                    {g.licenseName}{' '}
                    <span className="font-mono text-[12px] font-normal text-ink-muted">
                      ({g.license})
                    </span>
                  </h3>
                  <p className="mt-1 text-[13px] text-ink-muted">
                    Families: {g.families.join(', ')}
                  </p>
                </div>
                <div className="flex items-center gap-4 sm:col-span-5 sm:justify-end">
                  <span className="mono-label text-ink-muted">
                    {g.count} files
                  </span>
                  {g.licenseUrl && (
                    <a
                      href={g.licenseUrl}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="btn-small"
                    >
                      License text <ExternalLink className="h-3 w-3" />
                    </a>
                  )}
                </div>
              </div>
            ))}
          </div>
        </section>

        <section>
          <div className="border-b border-hairline pb-4">
            <h2 className="font-sans text-[26px] font-bold leading-[31px] text-ink">
              Core components &amp; fonts
            </h2>
          </div>

          <div className="overflow-x-auto border-b border-hairline">
            <table className="w-full min-w-[540px] text-left">
              <thead className="border-b border-hairline text-ink-muted">
                <tr className="mono-label">
                  <th className="py-3 pr-4 font-normal">Component</th>
                  <th className="py-3 pr-4 font-normal">Version / reference</th>
                  <th className="py-3 font-normal">License</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-hairline text-[14px]">
                <tr>
                  <td className="py-3.5 pr-4 font-semibold text-ink">llama.cpp / ggml</td>
                  <td className="py-3.5 pr-4 font-mono text-[12px] text-ink-muted">{LLAMA_COMMIT.slice(0, 12)}</td>
                  <td className="py-3.5 text-ink-muted">MIT</td>
                </tr>
                <tr>
                  <td className="py-3.5 pr-4 font-semibold text-ink">Arm KleidiAI</td>
                  <td className="py-3.5 pr-4 font-mono text-[12px] text-ink-muted">{KLEIDIAI_VERSION}</td>
                  <td className="py-3.5 text-ink-muted">BSD-3-Clause</td>
                </tr>
                <tr>
                  <td className="py-3.5 pr-4 font-semibold text-ink">Flutter SDK &amp; packages</td>
                  <td className="py-3.5 pr-4 font-mono text-[12px] text-ink-muted">3.50.3</td>
                  <td className="py-3.5 text-ink-muted">BSD-3-Clause / MIT / Apache-2.0</td>
                </tr>
                <tr>
                  <td className="py-3.5 pr-4 font-semibold text-ink">Firebase &amp; Google Sign-In</td>
                  <td className="py-3.5 pr-4 text-ink-muted">Android / Flutter SDKs</td>
                  <td className="py-3.5 text-ink-muted">BSD-3-Clause / Apache-2.0</td>
                </tr>
                <tr>
                  <td className="py-3.5 pr-4 font-semibold text-ink">Inter, Source Serif 4, Lora, JetBrains Mono</td>
                  <td className="py-3.5 pr-4 text-ink-muted">Web &amp; app fonts</td>
                  <td className="py-3.5 text-ink-muted">SIL Open Font License 1.1</td>
                </tr>
              </tbody>
            </table>
          </div>
          <p className="mt-4 text-[13px] text-ink-muted">
            Full Dart/Flutter package license texts are viewable inside the app
            under <strong className="text-ink">Settings → About → Open-source licenses</strong>.
          </p>
        </section>
      </section>
    </div>
  );
}
