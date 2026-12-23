'use client';

import { useMemo, useState } from 'react';
import { ChevronDown, ChevronUp, ExternalLink, Search, ShieldCheck } from 'lucide-react';
import {
  CATEGORY_LABELS,
  CATEGORY_RANGES,
  RAM_TIERS,
  estimateFitForTier,
  formatBytes,
  formatContext,
  plainQuantLabel,
  supportsMultilingualWell,
  type CatalogModel,
  type GroupedModel,
  type ModelCategory,
} from '@/lib/catalog';
import { Pill, RelatedMeta } from './Glass';
import { Reveal } from './Motion';

const CATEGORY_OPTIONS: Array<{ value: 'all' | ModelCategory; label: string }> = [
  { value: 'all', label: 'All' },
  { value: 'ultraLightweight', label: `${CATEGORY_LABELS.ultraLightweight} (${CATEGORY_RANGES.ultraLightweight})` },
  { value: 'lightweight', label: `${CATEGORY_LABELS.lightweight} (${CATEGORY_RANGES.lightweight})` },
  { value: 'balanced', label: `${CATEGORY_LABELS.balanced} (${CATEGORY_RANGES.balanced})` },
  { value: 'advanced', label: `${CATEGORY_LABELS.advanced} (${CATEGORY_RANGES.advanced})` },
];

export function ModelsCatalogClient({
  groups,
  families,
  totalVariants,
  generatedAt,
}: {
  groups: GroupedModel[];
  families: string[];
  totalVariants: number;
  generatedAt: string;
}) {
  const [query, setQuery] = useState('');
  const [family, setFamily] = useState<string>('all');
  const [category, setCategory] = useState<'all' | ModelCategory>('all');
  const [ramTierId, setRamTierId] = useState<string>('all');
  const [viewMode, setViewMode] = useState<'grouped' | 'all'>('grouped');
  const [selectedVariantByName, setSelectedVariantByName] = useState<Record<string, string>>({});
  const [expandedId, setExpandedId] = useState<string | null>(null);

  const selectedTier = RAM_TIERS.find((t) => t.id === ramTierId) ?? null;

  const filteredGroups = useMemo(() => {
    const q = query.trim().toLowerCase();
    return groups.filter((g) => {
      if (family !== 'all' && g.family !== family) return false;
      if (category !== 'all' && g.category !== category) return false;
      if (selectedTier) {
        const fitsAny = g.variants.some(
          (v) => estimateFitForTier(v, selectedTier).fit !== 'notRecommended'
        );
        if (!fitsAny) return false;
      }
      if (!q) return true;
      return (
        g.name.toLowerCase().includes(q) ||
        g.family.toLowerCase().includes(q) ||
        g.developer.toLowerCase().includes(q) ||
        g.licenseName.toLowerCase().includes(q) ||
        g.languages.some((l) => l.toLowerCase().includes(q)) ||
        (q.includes('hindi') && g.isMultilingual) ||
        g.variants.some(
          (v) =>
            v.quantization.toLowerCase().includes(q) ||
            plainQuantLabel(v.quantization).toLowerCase().includes(q)
        )
      );
    });
  }, [groups, family, category, selectedTier, query]);

  const flatVariants = useMemo(() => {
    const q = query.trim().toLowerCase();
    const all: CatalogModel[] = groups.flatMap((g) => g.variants);
    return all.filter((m) => {
      if (family !== 'all' && m.family !== family) return false;
      if (category !== 'all' && m.category !== category) return false;
      if (selectedTier && estimateFitForTier(m, selectedTier).fit === 'notRecommended') {
        return false;
      }
      if (!q) return true;
      return (
        m.name.toLowerCase().includes(q) ||
        m.family.toLowerCase().includes(q) ||
        m.developer.toLowerCase().includes(q) ||
        m.quantization.toLowerCase().includes(q) ||
        plainQuantLabel(m.quantization).toLowerCase().includes(q) ||
        m.licenseName.toLowerCase().includes(q) ||
        (q.includes('hindi') && supportsMultilingualWell(m))
      );
    });
  }, [groups, family, category, selectedTier, query]);

  const activeCount = viewMode === 'grouped' ? filteredGroups.length : flatVariants.length;

  return (
    <div className="space-y-7">
      <div className="flex flex-wrap items-center justify-between gap-4 border-b border-hairline pb-5">
        <p className="mono-count text-ink">
          {activeCount}{' '}
          <span className="text-ink-muted">
            {viewMode === 'grouped' ? 'models' : 'files'} · {generatedAt.slice(0, 10)}
          </span>
        </p>

        <div className="flex flex-wrap items-center gap-2">
          <div className="relative">
            <label htmlFor="model-search" className="sr-only">
              Search models
            </label>
            <Search className="pointer-events-none absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-ink-muted" />
            <input
              id="model-search"
              type="search"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Search…"
              className="h-[30px] w-full min-w-[200px] rounded-[8px] border border-surface-strong bg-surface-card pl-8 pr-3 text-[13px] text-ink placeholder:text-ink-muted transition-colors focus:border-hairline-strong focus:outline-none sm:w-[220px]"
            />
          </div>

          <label htmlFor="family-filter" className="sr-only">
            Filter by family
          </label>
          <select
            id="family-filter"
            value={family}
            onChange={(e) => setFamily(e.target.value)}
            className="h-[28px] rounded-[8px] border border-surface-strong bg-surface-card px-3 text-[13px] text-ink focus:border-hairline-strong focus:outline-none"
          >
            <option value="all">Families ({families.length})</option>
            {families.map((f) => (
              <option key={f} value={f}>
                {f}
              </option>
            ))}
          </select>

          <label htmlFor="ram-filter" className="sr-only">
            Filter by phone RAM
          </label>
          <select
            id="ram-filter"
            value={ramTierId}
            onChange={(e) => setRamTierId(e.target.value)}
            className="h-[28px] rounded-[8px] border border-surface-strong bg-surface-card px-3 text-[13px] text-ink focus:border-hairline-strong focus:outline-none"
          >
            <option value="all">Any RAM</option>
            {RAM_TIERS.map((t) => (
              <option key={t.id} value={t.id}>
                {t.label}
              </option>
            ))}
          </select>

          <select
            aria-label="Catalog view mode"
            value={viewMode}
            onChange={(e) => setViewMode(e.target.value as 'grouped' | 'all')}
            className="h-[28px] rounded-[8px] border border-surface-strong bg-surface-card px-3 text-[13px] text-ink focus:border-hairline-strong focus:outline-none"
          >
            <option value="grouped">Grouped ({groups.length})</option>
            <option value="all">Table ({totalVariants})</option>
          </select>
        </div>
      </div>

      <div className="flex flex-wrap gap-2">
        {CATEGORY_OPTIONS.map((opt) => (
          <button
            key={opt.value}
            type="button"
            onClick={() => setCategory(opt.value)}
            className={category === opt.value ? 'nav-pill-active' : 'nav-pill'}
          >
            {opt.label}
          </button>
        ))}
      </div>

      {viewMode === 'grouped' ? (
        filteredGroups.length === 0 ? (
          <div className="paper-card p-10 text-center">
            <p className="font-serif text-[17px] text-ink-muted">
              No models match those filters.
            </p>
          </div>
        ) : (
          <div className="grid gap-5 md:grid-cols-2">
            {filteredGroups.map((group, idx) => {
              const activeId =
                selectedVariantByName[group.name] ?? group.defaultVariant.id;
              const selected =
                group.variants.find((v) => v.id === activeId) ??
                group.defaultVariant;
              const isOpen = expandedId === selected.id;
              const fit = selectedTier
                ? estimateFitForTier(selected, selectedTier)
                : null;

              return (
                <Reveal key={group.name} delay={(idx % 2) * 60}>
                  <article className="paper-card card-interactive group flex h-full flex-col p-7">
                    <RelatedMeta
                      label={group.family}
                      trailing={group.parameterLabel}
                    />

                    <h2 className="mt-4 font-sans text-[20px] font-bold leading-[26px] text-ink">
                      {group.name}
                    </h2>

                    <div className="mt-4 flex flex-wrap gap-1.5">
                      {group.variants.map((v) => {
                        const plain = plainQuantLabel(v.quantization);
                        const active = v.id === selected.id;
                        return (
                          <button
                            key={v.id}
                            type="button"
                            onClick={() =>
                              setSelectedVariantByName((prev) => ({
                                ...prev,
                                [group.name]: v.id,
                              }))
                            }
                            className={`h-[28px] rounded-[8px] border px-3 text-[13px] transition-all duration-150 ${
                              active
                                ? 'border-primary bg-primary font-medium text-on-primary'
                                : 'border-hairline bg-surface-strong text-ink hover:border-hairline-strong'
                            }`}
                          >
                            {plain} · {formatBytes(v.downloadSizeBytes)}
                          </button>
                        );
                      })}
                    </div>

                    <div className="mt-4 flex flex-wrap gap-1.5">
                      <Pill>{formatContext(selected.contextLength)} ctx</Pill>
                      {group.isMultilingual && (
                        <Pill tone="success">Hindi &amp; multilingual</Pill>
                      )}
                      {group.isThinking && <Pill tone="accent">Reasoning</Pill>}
                      {fit && (
                        <Pill
                          tone={
                            fit.fit === 'recommended'
                              ? 'success'
                              : fit.fit === 'possible'
                                ? 'warning'
                                : 'danger'
                          }
                        >
                          {fit.fit === 'recommended'
                            ? 'Runs well'
                            : fit.fit === 'possible'
                              ? 'May run'
                              : 'Too heavy'}
                        </Pill>
                      )}
                    </div>

                    <div className="mt-auto pt-6">
                    <div className="flex items-center justify-between border-t border-hairline pt-4 text-[13px] text-ink-muted">
                      <span className="inline-flex items-center gap-1.5 truncate pr-2">
                        <ShieldCheck className="h-3.5 w-3.5 shrink-0 text-ink-muted" />
                        <span className="truncate">{group.licenseName}</span>
                      </span>
                      <button
                        type="button"
                        onClick={() => setExpandedId(isOpen ? null : selected.id)}
                        className="btn-small shrink-0"
                      >
                        {isOpen ? 'Hide' : 'SHA-256'}
                        {isOpen ? (
                          <ChevronUp className="h-3.5 w-3.5" />
                        ) : (
                          <ChevronDown className="h-3.5 w-3.5" />
                        )}
                      </button>
                    </div>
                    </div>

                    {isOpen && (
                      <dl className="accordion-panel mt-4 space-y-2 border-t border-hairline pt-4 text-[13px]">
                        <div className="flex justify-between gap-3">
                          <dt className="text-ink-muted">Quant</dt>
                          <dd className="code-chip">{selected.quantization}</dd>
                        </div>
                        <div className="flex justify-between gap-3">
                          <dt className="text-ink-muted">Arch</dt>
                          <dd className="code-chip">{selected.architecture}</dd>
                        </div>
                        <div className="flex flex-col gap-1 pt-1">
                          <dt className="mono-label text-ink-muted">SHA-256</dt>
                          <dd className="break-all font-mono text-[11px] leading-[17px] text-ink">
                            {selected.sha256}
                          </dd>
                        </div>
                        <div className="flex flex-wrap gap-4 pt-2 text-[13px]">
                          <a
                            href={selected.repoUrl}
                            target="_blank"
                            rel="noopener noreferrer"
                            className="inline-flex items-center gap-1 font-medium text-ink underline underline-offset-4 hover:opacity-75"
                          >
                            Hugging Face <ExternalLink className="h-3 w-3" />
                          </a>
                          <a
                            href={selected.licenseUrl}
                            target="_blank"
                            rel="noopener noreferrer"
                            className="inline-flex items-center gap-1 font-medium text-ink underline underline-offset-4 hover:opacity-75"
                          >
                            License <ExternalLink className="h-3 w-3" />
                          </a>
                        </div>
                      </dl>
                    )}
                  </article>
                </Reveal>
              );
            })}
          </div>
        )
      ) : (
        <div className="overflow-x-auto border-b border-hairline">
          <table className="w-full min-w-[740px] text-left">
            <thead className="border-b border-hairline text-ink-muted">
              <tr className="mono-label">
                <th className="py-3 pr-4 font-normal">Model</th>
                <th className="py-3 pr-4 font-normal">Family</th>
                <th className="py-3 pr-4 font-normal">Quant</th>
                <th className="py-3 pr-4 font-normal">Size</th>
                <th className="py-3 pr-4 font-normal">Ctx</th>
                <th className="py-3 pr-4 font-normal">License</th>
                <th className="py-3 font-normal">Repo</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-hairline text-[13px]">
              {flatVariants.map((m) => (
                <tr key={m.id} className="transition-colors hover:bg-surface-card">
                  <td className="py-3.5 pr-4 font-semibold text-ink">
                    {m.name}
                  </td>
                  <td className="py-3.5 pr-4 text-ink-muted">{m.family}</td>
                  <td className="py-3.5 pr-4">
                    <code className="code-chip">{m.quantization}</code>
                  </td>
                  <td className="py-3.5 pr-4 font-mono text-[12px] text-ink">
                    {formatBytes(m.downloadSizeBytes)}
                  </td>
                  <td className="py-3.5 pr-4 text-ink-muted">
                    {formatContext(m.contextLength)}
                  </td>
                  <td className="py-3.5 pr-4 text-ink-muted">{m.licenseName}</td>
                  <td className="py-3.5">
                    <a
                      href={m.repoUrl}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="inline-flex items-center gap-1 font-medium text-ink underline underline-offset-4 hover:opacity-75"
                    >
                      Open <ExternalLink className="h-3 w-3" />
                    </a>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
