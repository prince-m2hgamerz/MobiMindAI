import type { Metadata } from 'next';
import { ModelsCatalogClient } from '@/components/ModelsCatalogClient';
import { PageHeader } from '@/components/Glass';
import { catalogData, catalogModels, getFamilies, getGroupedModels } from '@/lib/catalog';

export const metadata: Metadata = {
  title: 'Model Catalog',
  description:
    'Browse all 39 verified open-weight GGUF models supported by MobiMind AI, grouped by base model with sizes, families, SHA-256 checksums, and licenses.',
};

export default function ModelsPage() {
  const groups = getGroupedModels();
  const families = getFamilies();

  return (
    <div className="pb-12">
      <PageHeader
        eyebrow="Verified catalog"
        title="Model Catalog"
        statementLead={`${catalogModels.length} GGUF files`}
        statementRest={`across ${families.length} open-weight families, generated directly from the app’s bundled catalog.`}
        description="Models are never bundled inside the APK — you download only what fits your phone over HTTPS from huggingface.co, verified against SHA-256 before install."
      />

      <section className="mx-auto max-w-[1280px] px-5 sm:px-10 lg:px-20">
        <ModelsCatalogClient
          groups={groups}
          families={families}
          totalVariants={catalogModels.length}
          generatedAt={catalogData.generatedAt}
        />
      </section>
    </div>
  );
}
