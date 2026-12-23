import type { Metadata } from 'next';
import { DeviceGuideClient } from '@/components/DeviceGuideClient';
import { PageHeader } from '@/components/Glass';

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
        statementLead="Memory fit"
        statementRest="estimated conservatively from the exact formula running inside MobiMind AI."
        description="Select your phone’s RAM tier below to see which catalog files run comfortably, run tightly, or exceed safe Android limits."
      />

      <section className="mx-auto max-w-[1280px] space-y-12 px-5 sm:px-10 lg:px-20">
        <DeviceGuideClient />

        <div className="paper-card p-8">
          <p className="mono-label text-ink-muted">Formula</p>
          <h2 className="mt-2 font-sans text-[21px] font-bold leading-[27px] text-ink">
            How the memory estimate works
          </h2>
          <pre className="mt-4 overflow-x-auto rounded-[8px] border border-hairline bg-surface-strong p-4 font-mono text-[13px] leading-[22px] text-ink">
            requiredRamBytes = weightsBytes + (kvBytesPerToken × contextTokens) + max(64 MB, 0.12 × weightsBytes)
          </pre>
          <ul className="mt-5 list-disc space-y-2 pl-5 text-[15px] leading-[22px] text-ink-muted">
            <li>
              <strong className="font-semibold text-ink">Runs well:</strong> fits within the safe budget (45% of nominal total RAM on this page; inside the app it also checks currently available RAM × 80%).
            </li>
            <li>
              <strong className="font-semibold text-ink">May run:</strong> fits only within the tighter ceiling (55% of total RAM); close background apps first.
            </li>
            <li>
              <strong className="font-semibold text-ink">6 GB phones:</strong> Android reserves roughly 0.4–0.9 GiB for the kernel, GPU, and modem, so a phone advertised as 6 GB reports ~5.1–5.5 GiB usable and maps to the <strong className="font-semibold text-ink">6 – 8 GB</strong> tier.
            </li>
            <li>
              These figures are conservative estimates — not guarantees of speed or stability. Real speed is measured on-device after your first chat reply.
            </li>
          </ul>
        </div>
      </section>
    </div>
  );
}
