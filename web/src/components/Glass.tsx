import Link from 'next/link';

/** No-op kept only if imported externally; the editorial theme uses flat paper surfaces. */
export function AmbientBackdrop() {
  return null;
}

export function GlassCard({
  children,
  className = '',
}: {
  children: React.ReactNode;
  className?: string;
}) {
  return <div className={`paper-card p-6 sm:p-8 ${className}`}>{children}</div>;
}

export function BadgeNew({ children }: { children: React.ReactNode }) {
  return (
    <span className="inline-flex h-[21px] items-center rounded-[4px] bg-primary px-2 font-sans text-[11px] font-medium uppercase leading-none tracking-[0.06em] text-on-primary">
      {children}
    </span>
  );
}

export function RelatedMeta({
  label,
  trailing,
  dark = false,
}: {
  label: string;
  trailing?: string;
  dark?: boolean;
}) {
  return (
    <div className="flex items-center gap-2">
      <span
        aria-hidden="true"
        className={`inline-flex h-[18px] w-9 shrink-0 items-center justify-center rounded-full border text-[11px] leading-none tracking-[0.12em] ${
          dark
            ? 'border-hairline-dark bg-control-dark text-on-primary'
            : 'border-hairline bg-surface-strong text-ink-muted'
        }`}
      >
        ···
      </span>
      <span
        className={`mono-label truncate ${dark ? 'text-ink-faint' : 'text-ink-muted'}`}
      >
        {label}
      </span>
      {trailing && (
        <span
          className={`mono-label ml-auto shrink-0 ${
            dark ? 'text-ink-subtle' : 'text-ink-muted'
          }`}
        >
          {trailing}
        </span>
      )}
    </div>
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
    neutral: 'bg-surface-strong text-ink border-hairline',
    accent: 'bg-primary text-on-primary border-primary',
    success: 'bg-success-soft text-success border-success/20',
    warning: 'bg-warning-soft text-warning border-warning/20',
    danger: 'bg-danger-soft text-danger border-danger/20',
  }[tone];

  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-[4px] border px-2 py-0.5 font-sans text-[11px] font-medium leading-[16.5px] tracking-[0.02em] ${toneClass} ${className}`}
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
  statementLead,
  statementRest,
}: {
  eyebrow?: string;
  title: string;
  description: string;
  actions?: React.ReactNode;
  statementLead?: string;
  statementRest?: string;
}) {
  return (
    <header className="mx-auto max-w-[1280px] px-5 pt-12 pb-10 sm:px-10 lg:px-20 lg:pt-16 lg:pb-14">
      {eyebrow && (
        <div className="mb-4">
          <RelatedMeta label={eyebrow} />
        </div>
      )}
      {statementLead && statementRest ? (
        <h1 className="max-w-4xl text-[30px] leading-[1.24] tracking-[-0.01em] text-ink sm:text-[38px] lg:text-[41px] lg:leading-[51px]">
          <span className="font-sans font-semibold">{statementLead}</span>{' '}
          <span className="font-serif font-normal">{statementRest}</span>
        </h1>
      ) : (
        <h1 className="max-w-4xl font-sans text-[34px] font-bold leading-[1.1] tracking-[-0.015em] text-ink sm:text-[44px] lg:text-[52px] lg:leading-[56px]">
          {title}
        </h1>
      )}
      <p className="mt-5 max-w-[632px] font-serif text-[19px] font-normal leading-[29px] text-ink-muted sm:text-[21px] sm:leading-[31px]">
        {description}
      </p>
      {actions && (
        <div className="mt-7 flex flex-wrap items-center gap-3">{actions}</div>
      )}
      <div className="mt-10 border-b border-hairline" />
    </header>
  );
}

export function BrandButton({
  href,
  children,
  variant = 'primary',
  external = false,
}: {
  href: string;
  children: React.ReactNode;
  variant?: 'primary' | 'secondary' | 'light' | 'graphite' | 'small';
  external?: boolean;
}) {
  const classes = {
    primary: 'btn-primary',
    secondary: 'btn-secondary',
    light: 'btn-light',
    graphite: 'btn-graphite',
    small: 'btn-small',
  }[variant];

  if (external) {
    return (
      <a
        href={href}
        target="_blank"
        rel="noopener noreferrer"
        className={classes}
      >
        {children}
      </a>
    );
  }
  return (
    <Link href={href} className={classes}>
      {children}
    </Link>
  );
}
