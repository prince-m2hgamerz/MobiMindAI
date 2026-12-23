'use client';

import { useState } from 'react';
import { CheckCircle2, Info, AlertTriangle } from 'lucide-react';
import {
  RAM_TIERS,
  catalogModels,
  estimateFitForTier,
  formatBytes,
  formatContext,
  plainQuantLabel,
} from '@/lib/catalog';
import { GlassCard, Pill } from './Glass';

export function DeviceGuideClient() {
  const [tierId, setTierId] = useState('6gb');
  const tier = RAM_TIERS.find((t) => t.id === tierId) ?? RAM_TIERS[2];

  const rows = catalogModels
    .map((model) => ({
      model,
      estimate: estimateFitForTier(model, tier),
    }))
    .sort((a, b) => a.model.downloadSizeBytes - b.model.downloadSizeBytes);

  const recommended = rows.filter((r) => r.estimate.fit === 'recommended');
  const possible = rows.filter((r) => r.estimate.fit === 'possible');
  const tooHeavy = rows.filter((r) => r.estimate.fit === 'notRecommended');

  return (
    <div className="space-y-6">
      <GlassCard>
        <p className="text-sm font-semibold text-ink">Choose your phone’s RAM tier</p>
        <div className="mt-3 flex flex-wrap gap-2">
          {RAM_TIERS.map((t) => {
            const active = t.id === tier.id;
            return (
              <button
                key={t.id}
                type="button"
                onClick={() => setTierId(t.id)}
                className={`rounded-full border px-4 py-2 text-sm font-semibold transition ${
                  active
                    ? 'border-accent/60 bg-accent-strong text-white'
                    : 'border-border bg-surface/80 text-ink hover:bg-surface-alt'
                }`}
              >
                {t.label}
              </button>
            );
          })}
        </div>

        <div className="mt-5 grid gap-4 sm:grid-cols-3">
          <div className="rounded-2xl border border-border bg-surface/75 p-4">
            <p className="text-xs font-medium text-ink-tertiary">Safe budget (45% of total)</p>
            <p className="mt-1 font-mono text-xl font-semibold text-ink">
              {formatBytes(tier.safeBudgetBytes)}
            </p>
          </div>
          <div className="rounded-2xl border border-border bg-surface/75 p-4">
            <p className="text-xs font-medium text-ink-tertiary">Tight ceiling (55% of total)</p>
            <p className="mt-1 font-mono text-xl font-semibold text-ink">
              {formatBytes(tier.tightBudgetBytes)}
            </p>
          </div>
          <div className="rounded-2xl border border-border bg-surface/75 p-4">
            <p className="text-xs font-medium text-ink-tertiary">Catalog files fitting</p>
            <p className="mt-1 font-mono text-xl font-semibold text-success">
              {recommended.length} run well · {possible.length} may run
            </p>
          </div>
        </div>
        <p className="mt-4 text-sm text-ink-secondary">{tier.exampleNote}</p>
      </GlassCard>

      <section aria-labelledby="fit-recommended">
        <div className="mb-3 flex items-center gap-2">
          <CheckCircle2 className="h-5 w-5 text-success" />
          <h2 id="fit-recommended" className="font-serif text-2xl font-semibold text-ink">
            Runs well ({recommended.length})
          </h2>
        </div>
        {recommended.length === 0 ? (
          <GlassCard>
            <p className="text-sm text-ink-secondary">
              No catalog file fits comfortably in the safe budget for this tier. Check “May run” below.
            </p>
          </GlassCard>
        ) : (
          <GlassCard className="overflow-hidden p-0">
            <div className="overflow-x-auto">
              <table className="w-full min-w-[600px] text-left text-sm">
                <thead className="border-b border-border bg-surface-alt/60 text-xs font-semibold text-ink-secondary">
                  <tr>
                    <th className="px-5 py-3">Model</th>
                    <th className="px-5 py-3">Choice</th>
                    <th className="px-5 py-3">File size</th>
                    <th className="px-5 py-3">Estimated RAM</th>
                    <th className="px-5 py-3">Planned context</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border">
                  {recommended.map(({ model, estimate }) => (
                    <tr key={model.id}>
                      <td className="px-5 py-3 font-medium text-ink">{model.name}</td>
                      <td className="px-5 py-3 text-ink-secondary">
                        {plainQuantLabel(model.quantization)}{' '}
                        <span className="font-mono text-xs text-ink-tertiary">
                          ({model.quantization})
                        </span>
                      </td>
                      <td className="px-5 py-3 font-mono text-xs text-ink">
                        {formatBytes(model.downloadSizeBytes)}
                      </td>
                      <td className="px-5 py-3 font-mono text-xs text-success">
                        ≈ {formatBytes(estimate.requiredRamBytes)}
                      </td>
                      <td className="px-5 py-3 text-xs text-ink-secondary">
                        {formatContext(estimate.contextTokens)} tokens
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </GlassCard>
        )}
      </section>

      <section aria-labelledby="fit-possible">
        <div className="mb-3 flex items-center gap-2">
          <Info className="h-5 w-5 text-warning" />
          <h2 id="fit-possible" className="font-serif text-2xl font-semibold text-ink">
            May run tightly ({possible.length})
          </h2>
        </div>
        {possible.length === 0 ? (
          <GlassCard>
            <p className="text-sm text-ink-secondary">No models fall into the tight-fit range for this tier.</p>
          </GlassCard>
        ) : (
          <div className="grid gap-3 sm:grid-cols-2">
            {possible.map(({ model, estimate }) => (
              <GlassCard key={model.id} className="p-4">
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <p className="font-semibold text-ink">{model.name}</p>
                    <p className="text-xs text-ink-tertiary">
                      {plainQuantLabel(model.quantization)} · {formatBytes(model.downloadSizeBytes)} · ≈{' '}
                      {formatBytes(estimate.requiredRamBytes)} RAM
                    </p>
                  </div>
                  <Pill tone="warning">May run</Pill>
                </div>
              </GlassCard>
            ))}
          </div>
        )}
      </section>

      {tooHeavy.length > 0 && (
        <section aria-labelledby="fit-heavy">
          <div className="mb-3 flex items-center gap-2">
            <AlertTriangle className="h-5 w-5 text-danger" />
            <h2 id="fit-heavy" className="font-serif text-2xl font-semibold text-ink">
              Not recommended ({tooHeavy.length})
            </h2>
          </div>
          <GlassCard>
            <p className="text-sm leading-6 text-ink-secondary">
              These files exceed the tight memory ceiling for a {tier.label} device and may be closed
              by Android or fail to load:{' '}
              {tooHeavy.map((r) => `${r.model.name} (${r.model.quantization})`).join(', ')}.
            </p>
          </GlassCard>
        </section>
      )}
    </div>
  );
}
