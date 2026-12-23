import Link from 'next/link';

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
        className={`inline-flex h-[18px] w-9 shrink-0 items-center justify-center rounded-full border text-[11px] leading-none tracking-[0.12em] transition-colors duration-200 ${
          dark
            ? 'border-hairline-dark bg-control-dark text-on-primary group-hover:border-[#52514c]'
            : 'border-hairline bg-surface-strong text-ink-muted group-hover:border-hairline-strong'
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
  description?: string;
  actions?: React.ReactNode;
  statementLead?: string;
  statementRest?: string;
}) {
  return (
    <header className="mx-auto max-w-[1280px] px-5 pt-10 pb-8 sm:px-10 lg:px-20 lg:pt-14 lg:pb-12">
      {eyebrow && (
        <div className="hero-enter mb-4" style={{ animationDelay: '40ms' }}>
          <RelatedMeta label={eyebrow} />
        </div>
      )}
      {statementLead && statementRest ? (
        <h1
          className="hero-enter max-w-4xl text-[30px] leading-[1.24] tracking-[-0.01em] text-ink sm:text-[38px] lg:text-[41px] lg:leading-[51px]"
          style={{ animationDelay: '100ms' }}
        >
          <span className="font-sans font-semibold">{statementLead}</span>{' '}
          <span className="font-serif font-normal">{statementRest}</span>
        </h1>
      ) : (
        <h1
          className="hero-enter max-w-4xl font-sans text-[34px] font-bold leading-[1.1] tracking-[-0.015em] text-ink sm:text-[44px] lg:text-[52px] lg:leading-[56px]"
          style={{ animationDelay: '100ms' }}
        >
          {title}
        </h1>
      )}
      {description && (
        <p
          className="hero-enter mt-4 max-w-[600px] font-serif text-[18px] font-normal leading-[27px] text-ink-muted sm:text-[20px] sm:leading-[30px]"
          style={{ animationDelay: '160ms' }}
        >
          {description}
        </p>
      )}
      {actions && (
        <div
          className="hero-enter mt-6 flex flex-wrap items-center gap-3"
          style={{ animationDelay: '220ms' }}
        >
          {actions}
        </div>
      )}
      <div
        className="hero-rule-draw mt-9 h-px w-full bg-hairline"
        style={{ animationDelay: '260ms' }}
      />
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
    primary: 'btn-primary group',
    secondary: 'btn-secondary group',
    light: 'btn-light group',
    graphite: 'btn-graphite group',
    small: 'btn-small group',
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
