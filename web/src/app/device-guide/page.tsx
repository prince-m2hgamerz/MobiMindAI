import type { Metadata } from 'next';
import { DeviceGuideClient } from '@/components/DeviceGuideClient';
import { PageHeader } from '@/components/Glass';
import { Reveal } from '@/components/Motion';

export const metadata: Metadata = {
  title: 'Device Guide',
  description:
    'Check which open-weight AI models fit 2 GB, 3–4 GB, 6–8 GB, 12–16 GB, and 24–32 GB Android phones using MobiMind AI’s conservative memory formula.',
};

export default function DeviceGuidePage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Compatibility"
        title="Device Guide"
        statementLead="Pick your RAM"
        statementRest="to see which models fit."
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <DeviceGuideClient />

        <Reveal>
          <div className="paper-card p-8">
            <p className="mono-label text-ink-muted">Formula</p>
            <pre className="mt-3 overflow-x-auto rounded-[8px] border border-hairline bg-surface-strong p-4 font-mono text-[13px] leading-[22px] text-ink">
              requiredRamBytes = weightsBytes + (kvBytesPerToken × contextTokens) + max(64 MB, 0.12 × weightsBytes)
            </pre>
            <p className="mt-3 text-[13px] text-ink-muted">
              6 GB phones reserve ~0.4–0.9 GiB for Android and map to the{' '}
              <strong className="font-semibold text-ink">6 – 8 GB</strong> tier.
              Estimates only; real speed is measured after your first reply.
            </p>
          </div>
        </Reveal>
      </section>
    </div>
  );
}
