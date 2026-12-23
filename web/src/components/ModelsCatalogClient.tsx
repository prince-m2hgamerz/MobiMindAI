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
import { Pill } from './Glass';

const CATEGORY_OPTIONS: Array<{ value: 'all' | ModelCategory; label: string }> = [
  { value: 'all', label: 'All sizes' },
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

  return (
    <div className="space-y-6">
      <div className="glass-card rounded-3xl p-5 sm:p-6">
        <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-4">
          <div className="lg:col-span-2">
            <label htmlFor="model-search" className="sr-only">
              Search models
            </label>
            <div className="relative">
              <Search className="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-ink-tertiary" />
              <input
                id="model-search"
                type="search"
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder="Search model, family, license, Hindi, or Q4_K_M…"
                className="w-full rounded-2xl border border-border bg-surface py-2.5 pl-10 pr-4 text-sm text-ink placeholder:text-ink-tertiary focus:border-accent-strong focus:outline-none focus:ring-2 focus:ring-accent/25"
              />
            </div>
          </div>

          <div>
            <label htmlFor="family-filter" className="sr-only">
              Filter by family
            </label>
            <select
              id="family-filter"
              value={family}
              onChange={(e) => setFamily(e.target.value)}
              className="w-full rounded-2xl border border-border bg-surface px-3.5 py-2.5 text-sm text-ink focus:border-accent-strong focus:outline-none"
            >
              <option value="all">All families ({families.length})</option>
              {families.map((f) => (
                <option key={f} value={f}>
                  {f}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label htmlFor="ram-filter" className="sr-only">
              Filter by phone RAM
            </label>
            <select
              id="ram-filter"
              value={ramTierId}
              onChange={(e) => setRamTierId(e.target.value)}
              className="w-full rounded-2xl border border-border bg-surface px-3.5 py-2.5 text-sm text-ink focus:border-accent-strong focus:outline-none"
            >
              <option value="all">Any phone RAM</option>
              {RAM_TIERS.map((t) => (
                <option key={t.id} value={t.id}>
                  Fits {t.label} RAM
                </option>
              ))}
            </select>
          </div>
        </div>

        <div className="mt-4 flex flex-wrap items-center justify-between gap-3">
          <div className="flex flex-wrap gap-2">
            {CATEGORY_OPTIONS.map((opt) => (
              <button
                key={opt.value}
                type="button"
                onClick={() => setCategory(opt.value)}
                className={`rounded-full border px-3 py-1.5 text-xs font-semibold transition ${
                  category === opt.value
                    ? 'border-accent/50 bg-accent-soft text-accent-strong'
                    : 'border-border bg-surface/70 text-ink-secondary hover:bg-surface-alt'
                }`}
              >
                {opt.label}
              </button>
            ))}
          </div>

          <div className="inline-flex rounded-full border border-border bg-surface/80 p-1 text-xs font-semibold">
            <button
              type="button"
              onClick={() => setViewMode('grouped')}
              className={`rounded-full px-3 py-1 transition ${
                viewMode === 'grouped'
                  ? 'bg-accent-strong text-white'
                  : 'text-ink-secondary hover:text-ink'
              }`}
            >
              Grouped ({groups.length})
            </button>
            <button
              type="button"
              onClick={() => setViewMode('all')}
              className={`rounded-full px-3 py-1 transition ${
                viewMode === 'all'
                  ? 'bg-accent-strong text-white'
                  : 'text-ink-secondary hover:text-ink'
              }`}
            >
              All files ({totalVariants})
            </button>
          </div>
        </div>

        <p className="mt-3 text-xs text-ink-tertiary">
          Showing{' '}
          <strong className="text-ink">
            {viewMode === 'grouped' ? filteredGroups.length : flatVariants.length}
          </strong>{' '}
          {viewMode === 'grouped' ? 'base models' : 'GGUF files'} from{' '}
          <code className="rounded bg-surface-alt px-1.5 py-0.5 font-mono text-[11px] text-ink">
            models_catalog.json
          </code>{' '}
          (verified {generatedAt.slice(0, 10)}).
        </p>
      </div>

      {viewMode === 'grouped' ? (
        filteredGroups.length === 0 ? (
          <div className="glass-card rounded-3xl p-8 text-center">
            <p className="text-sm text-ink-secondary">
              No models match those filters. Try clearing your search or choosing a larger RAM tier.
            </p>
          </div>
        ) : (
          <div className="grid gap-4 md:grid-cols-2">
            {filteredGroups.map((group) => {
              const activeId = selectedVariantByName[group.name] ?? group.defaultVariant.id;
              const selected =
                group.variants.find((v) => v.id === activeId) ?? group.defaultVariant;
              const isOpen = expandedId === selected.id;
              const fit = selectedTier ? estimateFitForTier(selected, selectedTier) : null;

              return (
                <article
                  key={group.name}
                  className="glass-card flex flex-col rounded-3xl p-5 sm:p-6"
                >
                  <div className="flex items-start justify-between gap-3">
                    <div>
                      <p className="text-xs font-semibold tracking-wide text-accent-strong">
                        {group.family} · {group.developer}
                      </p>
                      <h2 className="mt-1 font-serif text-xl font-semibold text-ink">
                        {group.name}
                      </h2>
                    </div>
                    <span className="shrink-0 rounded-xl border border-border bg-surface-alt px-2.5 py-1 font-mono text-xs font-semibold text-ink">
                      {group.parameterLabel}
                    </span>
                  </div>

                  <p className="mt-2.5 text-sm leading-6 text-ink-secondary">
                    {group.description}
                  </p>

                  <div className="mt-4 flex flex-wrap gap-1.5">
                    {group.variants.map((v) => {
                      const plain = plainQuantLabel(v.quantization);
                      const label = `${plain} · ${formatBytes(v.downloadSizeBytes)}`;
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
                          className={`rounded-full border px-3 py-1 text-xs font-semibold transition ${
                            active
                              ? 'border-accent/60 bg-accent-soft text-accent-strong'
                              : 'border-border bg-surface/70 text-ink-secondary hover:bg-surface-alt'
                          }`}
                        >
                          {label}
                        </button>
                      );
                    })}
                  </div>

                  <div className="mt-4 flex flex-wrap gap-1.5">
                    <Pill>{CATEGORY_LABELS[group.category]}</Pill>
                    <Pill>{formatContext(selected.contextLength)} context</Pill>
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

                  <div className="mt-4 flex items-center justify-between border-t border-border pt-3 text-xs text-ink-tertiary">
                    <span className="inline-flex items-center gap-1.5">
                      <ShieldCheck className="h-3.5 w-3.5 text-success" />
                      {group.licenseName}
                    </span>
                    <button
                      type="button"
                      onClick={() => setExpandedId(isOpen ? null : selected.id)}
                      className="inline-flex items-center gap-1 font-semibold text-accent-strong hover:underline"
                    >
                      {isOpen ? 'Hide technical' : 'Technical & SHA-256'}
                      {isOpen ? (
                        <ChevronUp className="h-3.5 w-3.5" />
                      ) : (
                        <ChevronDown className="h-3.5 w-3.5" />
                      )}
                    </button>
                  </div>

                  {isOpen && (
                    <dl className="mt-3 space-y-1.5 rounded-2xl border border-border bg-surface/75 p-3 text-xs">
                      <div className="flex justify-between gap-3">
                        <dt className="text-ink-tertiary">Quantization</dt>
                        <dd className="font-mono text-ink">{selected.quantization}</dd>
                      </div>
                      <div className="flex justify-between gap-3">
                        <dt className="text-ink-tertiary">Architecture</dt>
                        <dd className="font-mono text-ink">{selected.architecture}</dd>
                      </div>
                      <div className="flex justify-between gap-3">
                        <dt className="text-ink-tertiary">Download size</dt>
                        <dd className="font-mono text-ink">
                          {formatBytes(selected.downloadSizeBytes)} ({selected.downloadSizeBytes.toLocaleString()} bytes)
                        </dd>
                      </div>
                      <div className="flex flex-col gap-0.5 pt-1">
                        <dt className="text-ink-tertiary">SHA-256</dt>
                        <dd className="break-all font-mono text-[11px] text-ink">
                          {selected.sha256}
                        </dd>
                      </div>
                      <div className="flex flex-wrap gap-3 pt-2">
                        <a
                          href={selected.repoUrl}
                          target="_blank"
                          rel="noopener noreferrer"
                          className="inline-flex items-center gap-1 font-semibold text-accent-strong hover:underline"
                        >
                          Hugging Face repo <ExternalLink className="h-3 w-3" />
                        </a>
                        <a
                          href={selected.licenseUrl}
                          target="_blank"
                          rel="noopener noreferrer"
                          className="inline-flex items-center gap-1 font-semibold text-accent-strong hover:underline"
                        >
                          License terms <ExternalLink className="h-3 w-3" />
                        </a>
                      </div>
                    </dl>
                  )}
                </article>
              );
            })}
          </div>
        )
      ) : (
        <div className="glass-card overflow-hidden rounded-3xl">
          <div className="overflow-x-auto">
            <table className="w-full min-w-[760px] text-left text-sm">
              <thead className="border-b border-border bg-surface-alt/60 text-xs font-semibold text-ink-secondary">
                <tr>
                  <th className="px-4 py-3">Model</th>
                  <th className="px-4 py-3">Family</th>
                  <th className="px-4 py-3">Tier / Quant</th>
                  <th className="px-4 py-3">Size</th>
                  <th className="px-4 py-3">Context</th>
                  <th className="px-4 py-3">License</th>
                  <th className="px-4 py-3">Links</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-border">
                {flatVariants.map((m) => (
                  <tr key={m.id} className="hover:bg-surface-alt/35">
                    <td className="px-4 py-3 font-medium text-ink">
                      {m.name}
                      <div className="text-xs text-ink-tertiary">{m.parameterLabel}</div>
                    </td>
                    <td className="px-4 py-3 text-ink-secondary">{m.family}</td>
                    <td className="px-4 py-3">
                      <span className="font-medium text-ink">{plainQuantLabel(m.quantization)}</span>
                      <span className="ml-1.5 font-mono text-xs text-ink-tertiary">
                        {m.quantization}
                      </span>
                    </td>
                    <td className="px-4 py-3 font-mono text-xs text-ink">
                      {formatBytes(m.downloadSizeBytes)}
                    </td>
                    <td className="px-4 py-3 text-xs text-ink-secondary">
                      {formatContext(m.contextLength)}
                    </td>
                    <td className="px-4 py-3 text-xs text-ink-secondary">{m.licenseName}</td>
                    <td className="px-4 py-3 text-xs">
                      <a
                        href={m.repoUrl}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="inline-flex items-center gap-1 font-semibold text-accent-strong hover:underline"
                      >
                        Repo <ExternalLink className="h-3 w-3" />
                      </a>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}
