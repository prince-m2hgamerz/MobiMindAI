import type { Metadata } from 'next';
import Link from 'next/link';
import { ChevronDown } from 'lucide-react';
import { PageHeader } from '@/components/Glass';
import { SUPPORT_EMAIL } from '@/lib/site';

export const metadata: Metadata = {
  title: 'FAQ & Troubleshooting',
  description:
    'Answers to common questions about offline AI chat, slow replies, <think> tags, Wi-Fi-only downloads, RAM tiers, privacy, and Google Sign-In.',
};

const FAQS = [
  {
    q: 'Does MobiMind AI really work without internet?',
    a: 'Yes. You only need internet once to download a model file (or if you choose to enable optional cloud backup or submit a content report). After a model is installed and SHA-256 verified, chatting, browsing history, and changing settings work fully offline.',
  },
  {
    q: 'Do I need an account or API key?',
    a: 'No. Tap Continue offline on the sign-in screen to use the app with no account. No OpenAI, Anthropic, or Gemini API keys are needed or supported.',
  },
  {
    q: 'Are my chats end-to-end encrypted when cloud sync is on?',
    a: 'No. When cloud sync is off, chats remain in a private SQLite database on your device. If you explicitly turn on optional cloud sync, chats are stored in Google Cloud Firestore under your UID, protected by owner-only security rules and encrypted in transit (TLS) and at rest by Google Cloud — not end-to-end encrypted.',
  },
  {
    q: 'Why are model replies slow or why did my phone get warm?',
    a: 'Inference currently runs on your phone’s CPU only (GPU/Vulkan offload is disabled). Larger models decode fewer tokens per second. Try a Smaller or Balanced model (for example Qwen2.5 0.5B/1.5B, Gemma 3 1B, or Llama 3.2 1B) and shorter max answer length in Settings. When Android reports thermal throttling, MobiMind automatically caps CPU threads at 2 and disables blur to help cool the phone.',
  },
  {
    q: 'Why did my 6 GB phone previously show "3 – 4 GB"?',
    a: 'Android reserves roughly 0.4–0.9 GiB of RAM for the kernel, GPU, and modem, so a 6 GB phone reports ~5.1–5.5 GiB to apps. Version 1.0.0 updates the RAM tier thresholds so those phones correctly display 6 – 8 GB.',
  },
  {
    q: 'Why did a Qwen3 or SmolLM3 model return <think> </think> or empty text?',
    a: 'Hybrid reasoning models sometimes emit empty chain-of-thought tags with ChatML templates. MobiMind automatically strips old thinking tags from history, injects non-thinking directives, filters live output, and retries once in direct mode. If a model still feels slow or empty, switch to a direct-answer model such as Qwen2.5, Gemma 3, or Llama 3.2, and avoid extreme Q2_K compression.',
  },
  {
    q: 'Do downloads continue in the background?',
    a: 'No. Downloads run while MobiMind AI is open. If Android closes the app, active downloads pause automatically and keep their partial .part file so you can tap Resume next time. You can also turn on Wi-Fi only in Settings or Downloads.',
  },
  {
    q: 'Which models work well for Hindi or other languages?',
    a: 'Gemma 3, Qwen2.5, and Qwen3 generally handle Hindi and broader multilingual prompts much better than English-focused models such as SmolLM2 or TinyLlama. Even on multilingual models, answers are strongest in English on small phone-sized weights.',
  },
  {
    q: 'How do I report an offensive or unsafe AI response?',
    a: 'Tap the flag icon beneath any AI reply inside the chat screen, choose a reason, optionally add a note and choose whether to include the short reply snippet, and tap Submit report — without leaving the app.',
  },
  {
    q: 'Google Sign-In shows error [28444] developer console is not set up correctly',
    a: 'That error happens when the Android signing certificate SHA-1 does not match an OAuth client registered in the active Firebase project (mobimind-ai). Ensure Play App Signing / upload / debug SHA-1 fingerprints are registered without duplicates in another GCP project.',
  },
  {
    q: 'Is there an iOS version?',
    a: 'Not yet. MobiMind AI currently targets Android. iOS native compilation and Sign in with Apple are on the roadmap.',
  },
];

export default function FaqPage() {
  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Help"
        title="FAQ & Troubleshooting"
        description="Practical answers drawn directly from MobiMind AI’s implementation, known quirks, and device limits."
      />

      <section className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        {/* Hairline-ruled faq-row list (740px reading width per design spec) */}
        <div className="max-w-[740px] border-b border-hairline-strong">
          {FAQS.map((item) => (
            <details key={item.q} className="group border-t border-hairline-strong">
              <summary className="flex cursor-pointer list-none items-center justify-between gap-6 py-4 font-sans text-[16px] font-bold leading-[21px] text-ink">
                <span>{item.q}</span>
                <ChevronDown className="h-4 w-4 shrink-0 text-ink-muted transition-transform group-open:rotate-180" />
              </summary>
              <p className="pb-5 font-serif text-[17px] leading-[25.5px] text-ink-muted">
                {item.a}
              </p>
            </details>
          ))}
        </div>

        <p className="mt-10 max-w-[740px] text-[15px] leading-[22px] text-ink-muted">
          Still stuck? Email{' '}
          <a
            href={`mailto:${SUPPORT_EMAIL}`}
            className="font-medium text-ink underline underline-offset-4 hover:opacity-75"
          >
            {SUPPORT_EMAIL}
          </a>{' '}
          or visit the{' '}
          <Link
            href="/support"
            className="font-medium text-ink underline underline-offset-4 hover:opacity-75"
          >
            Support page
          </Link>
          .
        </p>
      </section>
    </div>
  );
}
