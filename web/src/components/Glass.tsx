import Link from 'next/link';

export function AmbientBackdrop() {
  return (
    <div
      aria-hidden="true"
      className="pointer-events-none fixed inset-0 -z-10 overflow-hidden"
    >
      <div
        className="absolute -left-24 -top-24 h-[34rem] w-[34rem] rounded-full blur-3xl"
        style={{ background: 'var(--mm-orb-warm)' }}
      />
      <div
        className="absolute -right-28 top-32 h-[32rem] w-[32rem] rounded-full blur-3xl"
        style={{ background: 'var(--mm-orb-cool)' }}
      />
      <div
        className="absolute bottom-[-8rem] left-1/3 h-[34rem] w-[34rem] rounded-full blur-3xl"
        style={{ background: 'var(--mm-orb-sand)' }}
      />
    </div>
  );
}

export function GlassCard({
  children,
  className = '',
}: {
  children: React.ReactNode;
  className?: string;
}) {
  return (
    <div className={`glass-card rounded-3xl p-6 ${className}`}>{children}</div>
  );
}

export function Pill({
  children,
  tone = 'neutral',
  className = '',
}: {
  children: React.ReactNode;
  tone?: 'neutral' | 'accent' | 'success' | 'warning' | 'danger';
  className?: string;
}) {
  const toneClass = {
    neutral: 'bg-surface-alt text-ink-secondary border-border',
    accent: 'bg-accent-soft text-accent-strong border-accent/25',
    success: 'bg-success-soft text-success border-success/25',
    warning: 'bg-warning-soft text-warning border-warning/25',
    danger: 'bg-danger-soft text-danger border-danger/25',
  }[tone];

  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-semibold tracking-wide ${toneClass} ${className}`}
    >
      {children}
    </span>
  );
}

export function PageHeader({
  eyebrow,
  title,
  description,
  actions,
}: {
  eyebrow?: string;
  title: string;
  description: string;
  actions?: React.ReactNode;
}) {
  return (
    <header className="mx-auto max-w-5xl px-4 pt-24 pb-8 sm:px-6 sm:pt-32 sm:pb-10">
      {eyebrow && <Pill tone="accent">{eyebrow}</Pill>}
      <h1 className="mt-4 font-serif text-[2rem] font-semibold leading-[1.12] tracking-tight text-ink sm:text-5xl">
        {title}
      </h1>
      <p className="mt-4 max-w-2xl text-sm leading-7 text-ink-secondary sm:text-base lg:text-lg">
        {description}
      </p>
      {actions && <div className="mt-6 flex flex-col gap-3 sm:flex-row sm:flex-wrap">{actions}</div>}
    </header>
  );
}

export function BrandButton({
  href,
  children,
  variant = 'primary',
}: {
  href: string;
  children: React.ReactNode;
  variant?: 'primary' | 'secondary';
}) {
  const classes =
    variant === 'primary'
      ? 'inline-flex items-center justify-center gap-2 rounded-full bg-accent-strong px-5 py-2.5 text-sm font-semibold text-white shadow-sm transition hover:opacity-92 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent-strong'
      : 'inline-flex items-center justify-center gap-2 rounded-full border border-border bg-glass-fill-strong px-5 py-2.5 text-sm font-semibold text-ink transition hover:bg-surface-alt focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent-strong';
  return (
    <Link href={href} className={classes}>
      {children}
    </Link>
  );
}
