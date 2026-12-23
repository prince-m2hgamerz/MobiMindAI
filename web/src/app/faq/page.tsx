import type { Metadata } from 'next';
import Link from 'next/link';
import { ChevronDown } from 'lucide-react';
import { PageHeader } from '@/components/Glass';
import { Reveal } from '@/components/Motion';
import { SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'FAQ & Troubleshooting',
  description:
    'Answers about offline AI chat, slow replies, <think> tags, downloads, RAM tiers, privacy, and Google Sign-In.',
};

const FAQS = [
  {
    q: 'Does it work fully offline?',
    a: 'Yes. Internet is only needed once to download a model (or for optional sync and content reports).',
  },
  {
    q: 'Do I need an account or API key?',
    a: 'No. Tap Continue offline to skip sign-in. No external AI API keys are used.',
  },
  {
    q: 'Is cloud sync end-to-end encrypted?',
    a: 'No. Optional Firestore sync uses TLS in transit and encryption at rest—not end-to-end encryption.',
  },
  {
    q: 'Why are replies slow or why does my phone get warm?',
    a: 'Inference is CPU-only. Pick a Smaller or Balanced model; when hot, MobiMind caps CPU threads at 2 and disables blur.',
  },
  {
    q: 'Why did my 6 GB phone show "3 – 4 GB" before?',
    a: 'Android reserves ~0.4–0.9 GiB. v1.0.0 maps ~5.1–5.5 GiB usable phones to the 6 – 8 GB tier.',
  },
  {
    q: 'Why did Qwen3 or SmolLM3 return <think> </think>?',
    a: 'Hybrid reasoning models can emit empty thought tags. MobiMind filters them and retries once; switch to Qwen2.5, Gemma 3, or Llama 3.2 for direct replies.',
  },
  {
    q: 'Do downloads run in the background?',
    a: 'Not yet. If Android closes the app, downloads pause cleanly and resume next launch. Wi-Fi-only mode is in Settings.',
  },
  {
    q: 'Which models support Hindi?',
    a: 'Gemma 3, Qwen2.5, and Qwen3 handle Hindi better than English-only models like SmolLM2 or TinyLlama.',
  },
  {
    q: 'How do I report an unsafe AI reply?',
    a: 'Tap the flag icon below any AI response to submit a report inside the app.',
  },
  {
    q: 'Google Sign-In error [28444]',
    a: 'The build SHA-1 does not match the OAuth client registered in Firebase project mobimind-ai.',
  },
  {
    q: 'Is there an iOS app?',
    a: 'Not yet. Android only in v1.0.0.',
  },
];

export default function FaqPage() {
  return (
    <div className="pb-12">
      <PageHeader eyebrow="Help" title="FAQ" />

      <section className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        <div className="max-w-[740px] border-b border-hairline-strong">
          {FAQS.map((item, idx) => (
            <Reveal key={item.q} delay={Math.min(idx * 35, 240)}>
              <details className="group border-t border-hairline-strong">
                <summary className="flex cursor-pointer list-none items-center justify-between gap-6 py-4 font-sans text-[16px] font-bold leading-[21px] text-ink transition-colors hover:text-ink-muted">
                  <span>{item.q}</span>
                  <ChevronDown className="h-4 w-4 shrink-0 text-ink-muted transition-transform duration-300 group-open:rotate-180" />
                </summary>
                <p className="accordion-panel pb-5 font-serif text-[17px] leading-[25.5px] text-ink-muted">
                  {item.a}
                </p>
              </details>
            </Reveal>
          ))}
        </div>

        <Reveal delay={120}>
          <p className="mt-8 text-[14px] text-ink-muted">
            More help:{' '}
            <a
              href={`mailto:${SUPPORT_EMAIL}`}
              className="font-medium text-ink underline underline-offset-4 hover:opacity-75"
            >
              {SUPPORT_EMAIL}
            </a>{' '}
            ·{' '}
            <Link
              href="/support"
              className="font-medium text-ink underline underline-offset-4 hover:opacity-75"
            >
              Support
            </Link>
          </p>
        </Reveal>
      </section>
    </div>
  );
}
