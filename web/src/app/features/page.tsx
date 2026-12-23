import type { Metadata } from 'next';
import { ArrowRight } from 'lucide-react';
import { BrandButton, PageHeader } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
import { KLEIDIAI_VERSION } from '@/lib/site';

export const metadata: Metadata = {
  title: 'Features',
  description:
    'Explore what MobiMind AI v1.0.0 includes: offline llama.cpp inference, Arm KleidiAI, grouped models, SHA-256 downloads, and in-app safety reporting.',
};

const FEATURES = [
  { index: '01', title: 'Offline chat', body: 'No internet needed after model download. Zero cloud fallback.' },
  { index: '02', title: `KleidiAI ${KLEIDIAI_VERSION}`, body: 'Background Dart isolate with KV-cache reuse and 16 KB alignment.' },
  { index: '03', title: 'Streaming controls', body: 'Stop, regenerate, edit, copy, Markdown, and <think> filtering.' },
  { index: '04', title: 'Honest RAM fit', body: 'Reads real Android memory, including reserved 6 GB tiers.' },
  { index: '05', title: 'Verified downloads', body: 'HTTPS huggingface.co, Range resume, Wi-Fi-only, SHA-256 check.' },
  { index: '06', title: 'Grouped models', body: 'Smaller, Balanced, and Better choices with Hindi labels.' },
  { index: '07', title: 'Thermal protection', body: 'Caps CPU threads at 2 and disables blur when hot.' },
  { index: '08', title: 'Safety & reporting', body: 'On-device filter plus Report button on every AI reply.' },
  { index: '09', title: 'Optional sync', body: 'No account needed. Firebase backup is not end-to-end encrypted.' },
];

export default function FeaturesPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Capabilities"
        title="Features"
        statementLead="Built for real phones,"
        statementRest="without tracking or cloud fallback."
        actions={
          <>
            <BrandButton href="/models">
              Model catalog
              <ArrowRight className="arrow-shift h-4 w-4" />
            </BrandButton>
            <BrandButton href="/device-guide" variant="secondary">
              RAM guide
            </BrandButton>
          </>
        }
      />

      <section className="mx-auto max-w-[1280px] space-y-14 px-5 sm:px-10 lg:px-20">
        <div className="grid gap-x-10 gap-y-9 md:grid-cols-2 lg:grid-cols-3">
          {FEATURES.map((f, idx) => (
            <Reveal key={f.index} delay={(idx % 3) * 70}>
              <div className="ruled-hover pt-5">
                <p className="mono-label text-ink-muted">{f.index}</p>
                <h2 className="mt-2 font-sans text-[18px] font-bold text-ink">
                  {f.title}
                </h2>
                <p className="mt-1.5 text-[15px] leading-[22px] text-ink-muted">
                  {f.body}
                </p>
              </div>
            </Reveal>
          ))}
        </div>

        <Reveal>
          <div className="paper-card p-8">
            <p className="mono-label text-ink-muted">Not shipped yet</p>
            <ul className="mt-3 grid gap-2 text-[15px] text-ink-muted sm:grid-cols-2">
              <li>— GPU / Vulkan offload</li>
              <li>— Background download service</li>
              <li>— Voice input &amp; PDF chat</li>
              <li>— iOS native build</li>
            </ul>
          </div>
        </Reveal>
      </section>
    </div>
  );
}
