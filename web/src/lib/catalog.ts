import rawCatalog from '@/data/models_catalog.json';

export type ModelCategory =
  | 'ultraLightweight'
  | 'lightweight'
  | 'balanced'
  | 'advanced';

export interface CatalogModel {
  id: string;
  name: string;
  family: string;
  developer: string;
  parameters: number;
  parameterLabel: string;
  quantization: string;
  category: ModelCategory;
  repoId: string;
  fileName: string;
  downloadSizeBytes: number;
  sha256: string;
  contextLength: number;
  architecture: string;
  kvBytesPerToken: number;
  languages: string[];
  capabilities: string[];
  license: string;
  licenseName: string;
  licenseUrl: string;
  repoUrl: string;
  description: string;
  verifiedAt: string;
}

export interface CatalogDocument {
  schemaVersion: number;
  generatedAt: string;
  source: string;
  checksumPolicy: string;
  estimatedRamFormula: string;
  models: CatalogModel[];
}

export interface GroupedModel {
  name: string;
  family: string;
  developer: string;
  parameterLabel: string;
  category: ModelCategory;
  contextLength: number;
  description: string;
  license: string;
  licenseName: string;
  licenseUrl: string;
  repoUrl: string;
  languages: string[];
  capabilities: string[];
  isThinking: boolean;
  isMultilingual: boolean;
  variants: CatalogModel[];
  defaultVariant: CatalogModel;
}

export const CATEGORY_LABELS: Record<ModelCategory, string> = {
  ultraLightweight: 'Ultra Lightweight',
  lightweight: 'Lightweight',
  balanced: 'Balanced',
  advanced: 'Advanced',
};

export const CATEGORY_RANGES: Record<ModelCategory, string> = {
  ultraLightweight: '135M – 500M',
  lightweight: '500M – 1.5B',
  balanced: '1.5B – 3B',
  advanced: '3B – 4B+',
};

export const catalogData = rawCatalog as CatalogDocument;
export const catalogModels: CatalogModel[] = catalogData.models;

const KIB = 1024;
const MIB = 1024 * KIB;
const GIB = 1024 * MIB;

export function formatBytes(bytes: number): string {
  if (bytes >= GIB) return `${(bytes / GIB).toFixed(2)} GB`;
  if (bytes >= MIB) return `${Math.round(bytes / MIB)} MB`;
  if (bytes >= KIB) return `${Math.round(bytes / KIB)} KB`;
  return `${bytes} B`;
}

export function formatContext(tokens: number): string {
  if (tokens >= 1024) {
    const k = tokens / 1024;
    return Number.isInteger(k) ? `${k}K` : `${k.toFixed(1)}K`;
  }
  return `${tokens}`;
}

export function plainQuantLabel(quant: string): string {
  const q = quant.trim().toUpperCase();
  if (q.startsWith('Q2') || q.startsWith('IQ2')) return 'Tiny';
  if (q === 'Q4_0' || q.startsWith('Q3') || q.startsWith('IQ3')) return 'Smaller';
  if (q.startsWith('Q4_K')) return 'Balanced';
  if (q.startsWith('Q5') || q.startsWith('Q6') || q.startsWith('Q8') || q === 'F16') {
    return 'Better';
  }
  return quant;
}

export function quantRank(quant: string): number {
  const q = quant.trim().toUpperCase();
  if (q.startsWith('Q2') || q.startsWith('IQ2')) return 0;
  if (q.startsWith('Q3') || q.startsWith('IQ3')) return 1;
  if (q === 'Q4_0') return 2;
  if (q.startsWith('Q4_K')) return 3;
  if (q.startsWith('Q5')) return 4;
  if (q.startsWith('Q6')) return 5;
  if (q.startsWith('Q8')) return 6;
  return 7;
}

export function isThinkingFamily(family: string): boolean {
  const key = family.trim().toLowerCase();
  return key === 'qwen3' || key === 'smollm3';
}

export function supportsMultilingualWell(model: CatalogModel): boolean {
  const family = model.family.trim().toLowerCase();
  const joined = model.languages.join(' ').toLowerCase();
  return (
    family === 'gemma 3' ||
    family === 'qwen2.5' ||
    family === 'qwen3' ||
    joined.includes('140+') ||
    joined.includes('hindi') ||
    joined.includes('29+')
  );
}

export function defaultVariantFor(variants: CatalogModel[]): CatalogModel {
  const q4km = variants.find((v) => v.quantization.toUpperCase() === 'Q4_K_M');
  if (q4km) return q4km;
  const balanced = variants.find((v) => plainQuantLabel(v.quantization) === 'Balanced');
  if (balanced) return balanced;
  const sorted = [...variants].sort((a, b) => a.downloadSizeBytes - b.downloadSizeBytes);
  return sorted[Math.floor(sorted.length / 2)];
}

export function getGroupedModels(models: CatalogModel[] = catalogModels): GroupedModel[] {
  const map = new Map<string, CatalogModel[]>();
  for (const m of models) {
    const existing = map.get(m.name);
    if (existing) existing.push(m);
    else map.set(m.name, [m]);
  }
  const groups: GroupedModel[] = [];
  for (const variants of map.values()) {
    const sorted = [...variants].sort(
      (a, b) => quantRank(a.quantization) - quantRank(b.quantization)
    );
    const rep = defaultVariantFor(sorted);
    groups.push({
      name: rep.name,
      family: rep.family,
      developer: rep.developer,
      parameterLabel: rep.parameterLabel,
      category: rep.category,
      contextLength: rep.contextLength,
      description: rep.description,
      license: rep.license,
      licenseName: rep.licenseName,
      licenseUrl: rep.licenseUrl,
      repoUrl: rep.repoUrl,
      languages: rep.languages,
      capabilities: rep.capabilities,
      isThinking: isThinkingFamily(rep.family),
      isMultilingual: supportsMultilingualWell(rep),
      variants: sorted,
      defaultVariant: rep,
    });
  }
  return groups;
}

export function getFamilies(): string[] {
  return Array.from(new Set(catalogModels.map((m) => m.family))).sort();
}

export interface RamTierSpec {
  id: string;
  label: string;
  description: string;
  physicalGb: number;
  safeBudgetBytes: number;
  tightBudgetBytes: number;
  exampleNote: string;
}

/**
 * Mirrors DeviceProfile safe/tight budget ratios from the Flutter app
 * (`0.45 * total` safe, `0.55 * total` tight) using nominal device RAM.
 */
export const RAM_TIERS: RamTierSpec[] = [
  {
    id: '2gb',
    label: '2 GB',
    description: 'Entry-level memory',
    physicalGb: 2,
    safeBudgetBytes: Math.round(2 * GIB * 0.45),
    tightBudgetBytes: Math.round(2 * GIB * 0.55),
    exampleNote: 'Stick to Ultra Lightweight models (e.g., SmolLM2 135M–360M).',
  },
  {
    id: '4gb',
    label: '3 – 4 GB',
    description: 'Light usage',
    physicalGb: 4,
    safeBudgetBytes: Math.round(4 * GIB * 0.45),
    tightBudgetBytes: Math.round(4 * GIB * 0.55),
    exampleNote: 'Compact 0.5B–1B quantized models run well with short contexts.',
  },
  {
    id: '6gb',
    label: '6 – 8 GB',
    description: 'Balanced',
    physicalGb: 6,
    safeBudgetBytes: Math.round(6 * GIB * 0.45),
    tightBudgetBytes: Math.round(6 * GIB * 0.55),
    exampleNote:
      'Phones advertising 6 GB RAM typically report ~5.1–5.5 GiB usable to Android and map to this tier.',
  },
  {
    id: '12gb',
    label: '12 – 16 GB',
    description: 'Enthusiast',
    physicalGb: 12,
    safeBudgetBytes: Math.round(12 * GIB * 0.45),
    tightBudgetBytes: Math.round(12 * GIB * 0.55),
    exampleNote: 'Comfortably runs 3B–4B models with longer context windows.',
  },
  {
    id: '24gb',
    label: '24 – 32 GB',
    description: 'Flagship',
    physicalGb: 24,
    safeBudgetBytes: Math.round(24 * GIB * 0.45),
    tightBudgetBytes: Math.round(24 * GIB * 0.55),
    exampleNote: 'Full catalog fits within the safe memory budget.',
  },
];

export type FitLevel = 'recommended' | 'possible' | 'notRecommended';

export function scratchBytesFor(model: CatalogModel): number {
  return Math.max(64 * MIB, Math.round(model.downloadSizeBytes * 0.12));
}

export function requiredRamForContext(model: CatalogModel, contextTokens: number): number {
  return (
    model.downloadSizeBytes +
    model.kvBytesPerToken * contextTokens +
    scratchBytesFor(model)
  );
}

export function estimateFitForTier(
  model: CatalogModel,
  tier: RamTierSpec
): { fit: FitLevel; contextTokens: number; requiredRamBytes: number } {
  const candidates = [512, 1024, 2048, 4096, 8192].filter(
    (c) => c <= model.contextLength
  );
  if (candidates.length === 0) candidates.push(512);

  let chosenCtx = candidates[0];
  let bestRequired = requiredRamForContext(model, chosenCtx);

  for (const ctx of candidates) {
    const req = requiredRamForContext(model, ctx);
    if (req <= tier.safeBudgetBytes) {
      chosenCtx = ctx;
      bestRequired = req;
    }
  }

  if (bestRequired <= tier.safeBudgetBytes) {
    return { fit: 'recommended', contextTokens: chosenCtx, requiredRamBytes: bestRequired };
  }

  const minReq = requiredRamForContext(model, candidates[0]);
  if (minReq <= tier.tightBudgetBytes) {
    return { fit: 'possible', contextTokens: candidates[0], requiredRamBytes: minReq };
  }

  return { fit: 'notRecommended', contextTokens: candidates[0], requiredRamBytes: minReq };
}

export function getLicenseGroups() {
  const map = new Map<
    string,
    {
      licenseName: string;
      license: string;
      licenseUrl: string;
      count: number;
      families: Set<string>;
      models: string[];
    }
  >();

  for (const m of catalogModels) {
    const key = `${m.licenseName} (${m.license})`;
    let group = map.get(key);
    if (!group) {
      group = {
        licenseName: m.licenseName,
        license: m.license,
        licenseUrl: m.licenseUrl,
        count: 0,
        families: new Set(),
        models: [],
      };
      map.set(key, group);
    }
    group.count += 1;
    group.families.add(m.family);
    if (!group.models.includes(m.name)) group.models.push(m.name);
  }

  return Array.from(map.values())
    .map((g) => ({
      ...g,
      families: Array.from(g.families).sort(),
      models: g.models.sort(),
    }))
    .sort((a, b) => b.count - a.count);
}
