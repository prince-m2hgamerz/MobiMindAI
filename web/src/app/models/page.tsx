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
        eyebrow="Catalog"
        title="Models"
        statementLead={`${catalogModels.length} verified files`}
        statementRest={`across ${families.length} open families.`}
        description="Downloaded separately over HTTPS from huggingface.co."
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
