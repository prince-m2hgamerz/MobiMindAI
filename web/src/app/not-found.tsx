import { BrandButton, RelatedMeta } from '@/components/Glass';

export default function NotFound() {
  return (
    <section className="mx-auto flex min-h-[70vh] max-w-[1280px] items-center px-5 py-24 sm:px-10 lg:px-20">
      <div className="paper-card max-w-[560px] p-8 sm:p-10">
        <RelatedMeta label="Error" trailing="404" />
        <h1 className="mt-5 font-sans text-[33px] font-bold leading-[37px] text-ink">
          Page not found
        </h1>
        <p className="mt-3 font-serif text-[17px] leading-[25.5px] text-ink-muted">
          That link doesn’t match any page on the MobiMind AI site. Try heading
          back home or browsing the verified model catalog.
        </p>
        <div className="mt-7 flex flex-wrap gap-3">
          <BrandButton href="/">Back home</BrandButton>
          <BrandButton href="/models" variant="secondary">
            Browse models
          </BrandButton>
        </div>
      </div>
    </section>
  );
}
