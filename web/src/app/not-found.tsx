import { BrandButton, RelatedMeta } from '@/components/Glass';

export default function NotFound() {
  return (
    <section className="mx-auto flex min-h-[70vh] max-w-[1280px] items-center px-5 py-24 sm:px-10 lg:px-20">
      <div className="hero-enter paper-card card-interactive max-w-[520px] p-8">
        <RelatedMeta label="Error" trailing="404" />
        <h1 className="mt-5 font-sans text-[33px] font-bold leading-[37px] text-ink">
          Page not found
        </h1>
        <p className="mt-2 font-serif text-[17px] text-ink-muted">
          This route doesn’t exist.
        </p>
        <div className="mt-6 flex flex-wrap gap-3">
          <BrandButton href="/">Home</BrandButton>
          <BrandButton href="/models" variant="secondary">
            Models
          </BrandButton>
        </div>
      </div>
    </section>
  );
}
