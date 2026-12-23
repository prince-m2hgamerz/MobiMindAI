'use client';

import { useState } from 'react';
import {
  RAM_TIERS,
  catalogModels,
  estimateFitForTier,
  formatBytes,
  formatContext,
  plainQuantLabel,
} from '@/lib/catalog';
import { Pill, RelatedMeta } from './Glass';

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
    <div className="space-y-12">
      <div className="paper-card p-8">
        <RelatedMeta label="Memory selector" trailing={tier.label} />
        <p className="mt-4 font-sans text-[16px] font-bold text-ink">
          Choose your phone’s RAM tier
        </p>
        <div className="mt-4 flex flex-wrap gap-2">
          {RAM_TIERS.map((t) => {
            const active = t.id === tier.id;
            return (
              <button
                key={t.id}
                type="button"
                onClick={() => setTierId(t.id)}
                className={`h-[36px] rounded-[10px] border px-5 text-[15px] transition ${
                  active
                    ? 'border-primary bg-primary font-medium text-on-primary'
                    : 'border-hairline bg-surface-strong text-ink hover:border-hairline-strong'
                }`}
              >
                {t.label}
              </button>
            );
          })}
        </div>

        <div className="mt-7 grid gap-6 border-t border-hairline pt-6 sm:grid-cols-3">
          <div>
            <p className="mono-label text-ink-muted">Safe budget (45% of total)</p>
            <p className="mt-1 font-mono text-[22px] text-ink">
              {formatBytes(tier.safeBudgetBytes)}
            </p>
          </div>
          <div>
            <p className="mono-label text-ink-muted">Tight ceiling (55% of total)</p>
            <p className="mt-1 font-mono text-[22px] text-ink">
              {formatBytes(tier.tightBudgetBytes)}
            </p>
          </div>
          <div>
            <p className="mono-label text-ink-muted">Catalog files fitting</p>
            <p className="mt-1 font-mono text-[22px] text-ink">
              {recommended.length} <span className="text-[14px] text-ink-muted">run well</span> ·{' '}
              {possible.length} <span className="text-[14px] text-ink-muted">tight</span>
            </p>
          </div>
        </div>
        <p className="mt-5 text-[15px] leading-[22px] text-ink-muted">
          {tier.exampleNote}
        </p>
      </div>

      {/* Runs well */}
      <section aria-labelledby="fit-recommended">
        <div className="border-b border-hairline pb-4">
          <p className="mono-count text-ink">
            {recommended.length} <span className="text-ink-muted">models run well</span>
          </p>
          <h2
            id="fit-recommended"
            className="mt-2 font-sans text-[26px] font-bold leading-[31px] text-ink"
          >
            Runs well on {tier.label}
          </h2>
        </div>

        {recommended.length === 0 ? (
          <p className="mt-5 font-serif text-[17px] text-ink-muted">
            No catalog file fits comfortably in the safe budget for this tier.
            Check “May run tightly” below.
          </p>
        ) : (
          <div className="overflow-x-auto border-b border-hairline">
            <table className="w-full min-w-[620px] text-left">
              <thead className="border-b border-hairline text-ink-muted">
                <tr className="mono-label">
                  <th className="py-3 pr-4 font-normal">Model</th>
                  <th className="py-3 pr-4 font-normal">Choice</th>
                  <th className="py-3 pr-4 font-normal">File size</th>
                  <th className="py-3 pr-4 font-normal">Estimated RAM</th>
                  <th className="py-3 font-normal">Planned context</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-hairline text-[14px]">
                {recommended.map(({ model, estimate }) => (
                  <tr key={model.id}>
                    <td className="py-3.5 pr-4 font-semibold text-ink">
                      {model.name}
                    </td>
                    <td className="py-3.5 pr-4 text-ink-muted">
                      {plainQuantLabel(model.quantization)}{' '}
                      <code className="code-chip ml-1">{model.quantization}</code>
                    </td>
                    <td className="py-3.5 pr-4 font-mono text-[12px] text-ink">
                      {formatBytes(model.downloadSizeBytes)}
                    </td>
                    <td className="py-3.5 pr-4 font-mono text-[12px] text-success">
                      ≈ {formatBytes(estimate.requiredRamBytes)}
                    </td>
                    <td className="py-3.5 text-ink-muted">
                      {formatContext(estimate.contextTokens)} tokens
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>

      {/* May run tightly */}
      <section aria-labelledby="fit-possible">
        <div className="border-b border-hairline pb-4">
          <h2
            id="fit-possible"
            className="font-sans text-[21px] font-bold leading-[27px] text-ink"
          >
            May run tightly ({possible.length})
          </h2>
        </div>
        {possible.length === 0 ? (
          <p className="mt-4 text-[15px] text-ink-muted">
            No models fall into the tight-fit range for this tier.
          </p>
        ) : (
          <div className="grid gap-x-8 md:grid-cols-2">
            {possible.map(({ model, estimate }) => (
              <div
                key={model.id}
                className="flex items-start justify-between gap-3 border-b border-hairline py-4"
              >
                <div>
                  <p className="font-sans text-[15px] font-semibold text-ink">
                    {model.name}
                  </p>
                  <p className="mt-0.5 text-[13px] text-ink-muted">
                    {plainQuantLabel(model.quantization)} ·{' '}
                    {formatBytes(model.downloadSizeBytes)} · ≈{' '}
                    {formatBytes(estimate.requiredRamBytes)} RAM
                  </p>
                </div>
                <Pill tone="warning">May run</Pill>
              </div>
            ))}
          </div>
        )}
      </section>

      {/* Not recommended */}
      {tooHeavy.length > 0 && (
        <section aria-labelledby="fit-heavy" className="border-t border-hairline pt-8">
          <h2
            id="fit-heavy"
            className="font-sans text-[21px] font-bold leading-[27px] text-ink"
          >
            Not recommended ({tooHeavy.length})
          </h2>
          <p className="mt-3 max-w-[760px] text-[15px] leading-[22px] text-ink-muted">
            These files exceed the tight memory ceiling for a {tier.label}{' '}
            device and may be closed by Android or fail to load:{' '}
            {tooHeavy
              .map((r) => `${r.model.name} (${r.model.quantization})`)
              .join(', ')}
            .
          </p>
        </section>
      )}
    </div>
  );
}
