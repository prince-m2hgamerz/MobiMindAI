import type { Metadata } from 'next';
import { ExternalLink } from 'lucide-react';
import { GlassCard, PageHeader } from '@/components/Glass';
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

      <section className="mx-auto max-w-5xl space-y-6 px-5 sm:px-6">
        <GlassCard>
          <h2 className="font-serif text-xl font-semibold text-ink">
            Model weights (downloaded separately)
          </h2>
          <p className="mt-2 text-sm leading-6 text-ink-secondary">
            Model files are not bundled in the APK or AAB. Users download unmodified GGUF weights
            directly from Hugging Face under each publisher’s license:
          </p>
          <div className="mt-4 space-y-3">
            {groups.map((g) => (
              <div
                key={`${g.licenseName}-${g.license}`}
                className="rounded-2xl border border-border bg-surface/75 p-4"
              >
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <h3 className="font-semibold text-ink">
                    {g.licenseName} ({g.license})
                  </h3>
                  <span className="rounded-full bg-accent-soft px-2.5 py-0.5 font-mono text-xs font-semibold text-accent-strong">
                    {g.count} files
                  </span>
                </div>
                <p className="mt-1.5 text-xs text-ink-tertiary">
                  Families: {g.families.join(', ')}
                </p>
                {g.licenseUrl && (
                  <a
                    href={g.licenseUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="mt-2 inline-flex items-center gap-1 text-xs font-semibold text-accent-strong hover:underline"
                  >
                    Read license text <ExternalLink className="h-3 w-3" />
                  </a>
                )}
              </div>
            ))}
          </div>
        </GlassCard>

        <GlassCard>
          <h2 className="font-serif text-xl font-semibold text-ink">Core components &amp; fonts</h2>
          <div className="mt-4 overflow-x-auto">
            <table className="w-full min-w-[540px] text-left text-sm">
              <thead className="border-b border-border text-xs font-semibold text-ink-secondary">
                <tr>
                  <th className="py-2 pr-4">Component</th>
                  <th className="py-2 pr-4">Version / Reference</th>
                  <th className="py-2">License</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-border text-xs sm:text-sm">
                <tr>
                  <td className="py-2.5 pr-4 font-medium text-ink">llama.cpp / ggml</td>
                  <td className="py-2.5 pr-4 font-mono text-xs text-ink-secondary">{LLAMA_COMMIT.slice(0, 12)}</td>
                  <td className="py-2.5 text-ink-secondary">MIT</td>
                </tr>
                <tr>
                  <td className="py-2.5 pr-4 font-medium text-ink">Arm KleidiAI</td>
                  <td className="py-2.5 pr-4 font-mono text-xs text-ink-secondary">{KLEIDIAI_VERSION}</td>
                  <td className="py-2.5 text-ink-secondary">BSD-3-Clause</td>
                </tr>
                <tr>
                  <td className="py-2.5 pr-4 font-medium text-ink">Flutter SDK &amp; packages</td>
                  <td className="py-2.5 pr-4 font-mono text-xs text-ink-secondary">3.50.3</td>
                  <td className="py-2.5 text-ink-secondary">BSD-3-Clause / MIT / Apache-2.0</td>
                </tr>
                <tr>
                  <td className="py-2.5 pr-4 font-medium text-ink">Firebase &amp; Google Sign-In</td>
                  <td className="py-2.5 pr-4 text-ink-secondary">Android / Flutter SDKs</td>
                  <td className="py-2.5 text-ink-secondary">BSD-3-Clause / Apache-2.0</td>
                </tr>
                <tr>
                  <td className="py-2.5 pr-4 font-medium text-ink">Inter, Lora, JetBrains Mono</td>
                  <td className="py-2.5 pr-4 text-ink-secondary">Bundled fonts</td>
                  <td className="py-2.5 text-ink-secondary">SIL Open Font License 1.1</td>
                </tr>
              </tbody>
            </table>
          </div>
          <p className="mt-4 text-xs text-ink-tertiary">
            Full Dart/Flutter package license texts are viewable inside the app under{' '}
            <strong>Settings → About → Open-source licenses</strong>.
          </p>
        </GlassCard>
      </section>
    </div>
  );
}
