import { BrandButton, GlassCard, Pill } from '@/components/Glass';

export default function NotFound() {
  return (
    <section className="mx-auto flex min-h-[75vh] max-w-2xl items-center px-5 pt-28 pb-16 sm:px-6">
      <GlassCard className="w-full p-8 text-center sm:p-10">
        <Pill tone="accent">404</Pill>
        <h1 className="mt-4 font-serif text-4xl font-semibold text-ink">
          Page not found
        </h1>
        <p className="mt-3 text-base text-ink-secondary">
          That link doesn’t match any page on the MobiMind AI site. Try heading back home or browsing the verified model catalog.
        </p>
        <div className="mt-6 flex flex-wrap justify-center gap-3">
          <BrandButton href="/">Back home</BrandButton>
          <BrandButton href="/models" variant="secondary">
            Browse models
          </BrandButton>
        </div>
      </GlassCard>
    </section>
  );
}
