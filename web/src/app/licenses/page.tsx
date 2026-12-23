import type { Metadata } from 'next';
import { ExternalLink } from 'lucide-react';
import { PageHeader } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
import { getLicenseGroups } from '@/lib/catalog';
import { KLEIDIAI_VERSION, LLAMA_COMMIT, PUBLISHER } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Licenses & Credits',
  description: `Open-source and model weight licenses for MobiMind AI by ${PUBLISHER}.`,
};

export default function LicensesPage() {
  const groups = getLicenseGroups();

  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Attribution"
        title="Licenses"
        description="Models are downloaded separately under each publisher’s terms."
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <Reveal>
          <section>
            <h2 className="border-b border-hairline pb-3 font-sans text-[22px] font-bold text-ink">
              Model weights
            </h2>
            <div className="divide-y divide-hairline border-b border-hairline">
              {groups.map((g) => (
                <div
                  key={`${g.licenseName}-${g.license}`}
                  className="grid gap-3 py-4 sm:grid-cols-12 sm:items-center"
                >
                  <div className="sm:col-span-7">
                    <h3 className="font-sans text-[15px] font-bold text-ink">
                      {g.licenseName}{' '}
                      <span className="font-mono text-[12px] font-normal text-ink-muted">
                        ({g.license})
                      </span>
                    </h3>
                    <p className="mt-0.5 text-[13px] text-ink-muted">
                      {g.families.join(', ')}
                    </p>
                  </div>
                  <div className="flex items-center gap-4 sm:col-span-5 sm:justify-end">
                    <span className="mono-label text-ink-muted">{g.count} files</span>
                    {g.licenseUrl && (
                      <a
                        href={g.licenseUrl}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="btn-small"
                      >
                        Text <ExternalLink className="h-3 w-3" />
                      </a>
                    )}
                  </div>
                </div>
              ))}
            </div>
          </section>
        </Reveal>

        <Reveal delay={70}>
          <section>
            <h2 className="border-b border-hairline pb-3 font-sans text-[22px] font-bold text-ink">
              Core stack
            </h2>
            <div className="overflow-x-auto border-b border-hairline">
              <table className="w-full min-w-[520px] text-left">
                <thead className="border-b border-hairline text-ink-muted">
                  <tr className="mono-label">
                    <th className="py-3 pr-4 font-normal">Component</th>
                    <th className="py-3 pr-4 font-normal">Ref</th>
                    <th className="py-3 font-normal">License</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-hairline text-[14px]">
                  <tr>
                    <td className="py-3 pr-4 font-semibold text-ink">llama.cpp / ggml</td>
                    <td className="py-3 pr-4 font-mono text-[12px] text-ink-muted">{LLAMA_COMMIT.slice(0, 12)}</td>
                    <td className="py-3 text-ink-muted">MIT</td>
                  </tr>
                  <tr>
                    <td className="py-3 pr-4 font-semibold text-ink">Arm KleidiAI</td>
                    <td className="py-3 pr-4 font-mono text-[12px] text-ink-muted">{KLEIDIAI_VERSION}</td>
                    <td className="py-3 text-ink-muted">BSD-3-Clause</td>
                  </tr>
                  <tr>
                    <td className="py-3 pr-4 font-semibold text-ink">Flutter &amp; packages</td>
                    <td className="py-3 pr-4 font-mono text-[12px] text-ink-muted">3.50.3</td>
                    <td className="py-3 text-ink-muted">BSD-3 / MIT / Apache-2.0</td>
                  </tr>
                  <tr>
                    <td className="py-3 pr-4 font-semibold text-ink">Firebase &amp; Google Sign-In</td>
                    <td className="py-3 pr-4 text-ink-muted">SDK</td>
                    <td className="py-3 text-ink-muted">BSD-3 / Apache-2.0</td>
                  </tr>
                  <tr>
                    <td className="py-3 pr-4 font-semibold text-ink">Inter, Source Serif 4, Lora, JetBrains Mono</td>
                    <td className="py-3 pr-4 text-ink-muted">Fonts</td>
                    <td className="py-3 text-ink-muted">SIL OFL 1.1</td>
                  </tr>
                </tbody>
              </table>
            </div>
          </section>
        </Reveal>
      </section>
    </div>
  );
}
