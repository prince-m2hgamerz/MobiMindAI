import type { Metadata } from 'next';
import { DeviceGuideClient } from '@/components/DeviceGuideClient';
import { GlassCard, PageHeader } from '@/components/Glass';

export const metadata: Metadata = {
  title: 'Device Guide',
  description:
    'Check which open-weight AI models fit 2 GB, 3–4 GB, 6–8 GB, 12–16 GB, and 24–32 GB Android phones using MobiMind AI’s conservative memory formula.',
};

export default function DeviceGuidePage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Device compatibility"
        title="Which models fit your phone’s RAM?"
        description="Select a memory tier below to see estimated model compatibility calculated from the exact formula inside the MobiMind AI app."
      />

      <section className="mx-auto max-w-6xl space-y-6 px-5 sm:px-6">
        <DeviceGuideClient />

        <GlassCard>
          <h2 className="font-serif text-xl font-semibold text-ink">
            How the memory estimate works
          </h2>
          <pre className="mt-3 overflow-x-auto rounded-2xl border border-border bg-surface-alt/70 p-4 font-mono text-xs leading-6 text-ink">
            requiredRamBytes = weightsBytes + (kvBytesPerToken × contextTokens) + max(64 MB, 0.12 × weightsBytes)
          </pre>
          <ul className="mt-4 list-disc space-y-2 pl-5 text-sm leading-6 text-ink-secondary">
            <li>
              <strong className="text-ink">Runs well:</strong> fits within the safe budget (45% of nominal total RAM on this page; inside the app it also checks currently available RAM × 80%).
            </li>
            <li>
              <strong className="text-ink">May run:</strong> fits only within the tighter ceiling (55% of total RAM); close background apps first.
            </li>
            <li>
              <strong className="text-ink">6 GB phones:</strong> Android reserves roughly 0.4–0.9 GiB for the kernel, GPU, and modem, so a phone advertised as 6 GB reports ~5.1–5.5 GiB usable and maps to the <strong className="text-ink">6 – 8 GB</strong> tier.
            </li>
            <li>
              These figures are conservative estimates — not guarantees of speed or stability. Real speed is measured on-device after your first chat reply.
            </li>
          </ul>
        </GlassCard>
      </section>
    </div>
  );
}
