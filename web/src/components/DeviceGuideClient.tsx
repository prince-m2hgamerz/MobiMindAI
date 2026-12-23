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
import { Reveal } from './Motion';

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
      <Reveal>
        <div className="paper-card p-7 sm:p-8">
          <RelatedMeta label="RAM tier" trailing={tier.label} />
          <div className="mt-5 flex flex-wrap gap-2">
            {RAM_TIERS.map((t) => {
              const active = t.id === tier.id;
              return (
                <button
                  key={t.id}
                  type="button"
                  onClick={() => setTierId(t.id)}
                  className={`h-[36px] rounded-[10px] border px-5 text-[14px] transition-all duration-150 ${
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

          <div className="mt-6 grid grid-cols-3 gap-4 border-t border-hairline pt-5">
            <div>
              <p className="mono-label text-ink-muted">Safe budget</p>
              <p className="mt-1 font-mono text-[20px] text-ink">
                {formatBytes(tier.safeBudgetBytes)}
              </p>
            </div>
            <div>
              <p className="mono-label text-ink-muted">Tight ceiling</p>
              <p className="mt-1 font-mono text-[20px] text-ink">
                {formatBytes(tier.tightBudgetBytes)}
              </p>
            </div>
            <div>
              <p className="mono-label text-ink-muted">Fits</p>
              <p className="mt-1 font-mono text-[20px] text-ink">
                {recommended.length}{' '}
                <span className="text-[12px] text-ink-muted">well</span> ·{' '}
                {possible.length}{' '}
                <span className="text-[12px] text-ink-muted">tight</span>
              </p>
            </div>
          </div>
        </div>
      </Reveal>

      <Reveal delay={60}>
        <section aria-labelledby="fit-recommended">
          <div className="border-b border-hairline pb-4">
            <h2
              id="fit-recommended"
              className="font-sans text-[24px] font-bold text-ink"
            >
              Runs well ({recommended.length})
            </h2>
          </div>

          {recommended.length === 0 ? (
            <p className="mt-4 text-[15px] text-ink-muted">
              No models fit comfortably in this tier.
            </p>
          ) : (
            <div className="overflow-x-auto border-b border-hairline">
              <table className="w-full min-w-[600px] text-left">
                <thead className="border-b border-hairline text-ink-muted">
                  <tr className="mono-label">
                    <th className="py-3 pr-4 font-normal">Model</th>
                    <th className="py-3 pr-4 font-normal">Choice</th>
                    <th className="py-3 pr-4 font-normal">Size</th>
                    <th className="py-3 pr-4 font-normal">RAM</th>
                    <th className="py-3 font-normal">Context</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-hairline text-[14px]">
                  {recommended.map(({ model, estimate }) => (
                    <tr key={model.id} className="transition-colors hover:bg-surface-card">
                      <td className="py-3 pr-4 font-semibold text-ink">
                        {model.name}
                      </td>
                      <td className="py-3 pr-4 text-ink-muted">
                        {plainQuantLabel(model.quantization)}{' '}
                        <code className="code-chip ml-1">{model.quantization}</code>
                      </td>
                      <td className="py-3 pr-4 font-mono text-[12px] text-ink">
                        {formatBytes(model.downloadSizeBytes)}
                      </td>
                      <td className="py-3 pr-4 font-mono text-[12px] text-success">
                        ≈ {formatBytes(estimate.requiredRamBytes)}
                      </td>
                      <td className="py-3 text-ink-muted">
                        {formatContext(estimate.contextTokens)}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </section>
      </Reveal>

      {possible.length > 0 && (
        <Reveal delay={90}>
          <section aria-labelledby="fit-possible">
            <div className="border-b border-hairline pb-4">
              <h2
                id="fit-possible"
                className="font-sans text-[20px] font-bold text-ink"
              >
                May run tightly ({possible.length})
              </h2>
            </div>
            <div className="grid gap-x-8 md:grid-cols-2">
              {possible.map(({ model, estimate }) => (
                <div
                  key={model.id}
                  className="flex items-center justify-between gap-3 border-b border-hairline py-3.5"
                >
                  <div>
                    <p className="text-[14px] font-semibold text-ink">{model.name}</p>
                    <p className="text-[12px] text-ink-muted">
                      {plainQuantLabel(model.quantization)} ·{' '}
                      {formatBytes(model.downloadSizeBytes)} · ≈{' '}
                      {formatBytes(estimate.requiredRamBytes)}
                    </p>
                  </div>
                  <Pill tone="warning">Tight</Pill>
                </div>
              ))}
            </div>
          </section>
        </Reveal>
      )}

      {tooHeavy.length > 0 && (
        <Reveal delay={110}>
          <p className="border-t border-hairline pt-6 text-[13px] text-ink-muted">
            <strong className="text-ink">Too heavy ({tooHeavy.length}):</strong>{' '}
            {tooHeavy
              .map((r) => `${r.model.name} (${r.model.quantization})`)
              .join(', ')}
            .
          </p>
        </Reveal>
      )}
    </div>
  );
}
