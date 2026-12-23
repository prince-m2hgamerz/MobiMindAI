export const SITE_URL = 'https://mobimind.m2hwebsolution.in';
export const SUPPORT_EMAIL = 'help@m2hwebsolution.in';
export const APP_NAME = 'MobiMind AI';
export const PUBLISHER = 'M2H Web Solution';
export const APP_ID = 'in.m2hwebsolution.mobimind';
export const APP_VERSION = '1.0.0';
export const BUILD_NUMBER = 1;
export const FIREBASE_PROJECT = 'mobimind-ai';
export const FIRESTORE_REGION = 'asia-south1';
export const LLAMA_COMMIT = 'b580dc116e822c85138c7dfcfc396ec60645cb23';
export const KLEIDIAI_VERSION = 'v1.32.0';
export const EFFECTIVE_DATE = '23 December 2026';

export const PRIMARY_NAV = [
  { href: '/features', label: 'Features' },
  { href: '/models', label: 'Models' },
  { href: '/device-guide', label: 'Device guide' },
  { href: '/faq', label: 'FAQ' },
  { href: '/safety', label: 'Safety' },
  { href: '/download', label: 'Download' },
] as const;

export const FOOTER_PRODUCT = [
  { href: '/features', label: 'Features' },
  { href: '/models', label: 'Model catalog' },
  { href: '/device-guide', label: 'Device guide' },
  { href: '/download', label: 'Download' },
  { href: '/changelog', label: 'Changelog' },
] as const;

export const FOOTER_RESOURCES = [
  { href: '/faq', label: 'FAQ & troubleshooting' },
  { href: '/about', label: 'About M2H Web Solution' },
  { href: '/support', label: 'Support & contact' },
  { href: '/licenses', label: 'Licenses & credits' },
] as const;

export const FOOTER_LEGAL = [
  { href: '/privacy', label: 'Privacy policy' },
  { href: '/terms', label: 'Terms of use (draft)' },
  { href: '/delete-account', label: 'Account & data deletion' },
  { href: '/safety', label: 'AI safety & reporting' },
] as const;

export const ALL_SITEMAP_ROUTES = [
  '',
  '/features',
  '/models',
  '/device-guide',
  '/download',
  '/faq',
  '/about',
  '/support',
  '/privacy',
  '/terms',
  '/delete-account',
  '/safety',
  '/licenses',
  '/changelog',
] as const;
