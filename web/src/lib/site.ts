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

export const GITHUB_REPO_URL = 'https://github.com/prince-m2hgamerz/MobiMindAI';
export const GITHUB_RELEASE_PAGE =
  'https://github.com/prince-m2hgamerz/MobiMindAI/releases/tag/v1.0.0';
export const GITHUB_APK_URL =
  'https://github.com/prince-m2hgamerz/MobiMindAI/releases/download/v1.0.0/MobiMind-AI-v1.0.0.apk';
export const APK_FILE_NAME = 'MobiMind-AI-v1.0.0.apk';
export const APK_SIZE_LABEL = '84.99 MB';
export const APK_SIZE_BYTES = 89115125;
export const APK_SHA256 =
  'ab904d83e9674a48fb4b005923edf26ec88a527b4d01beec41c266f0fc8785ef';
export const APK_CERT_SHA1 =
  '53:A6:36:C8:53:F2:8F:EE:F0:27:C3:6B:FC:D4:B4:0B:1A:1B:7F:00';
export const APK_CERT_SHA256 =
  'A7:AF:9A:D3:93:65:D3:C2:E8:12:35:49:35:27:22:CF:17:76:29:13:8D:3E:C1:FE:F4:45:BF:01:15:67:F4:53';

export const PRIMARY_NAV_LEFT = [
  { href: '/features', label: 'Features' },
  { href: '/models', label: 'Models' },
  { href: '/device-guide', label: 'Device guide' },
  { href: '/safety', label: 'Safety' },
] as const;

export const PRIMARY_NAV_RIGHT = [
  { href: '/faq', label: 'FAQ' },
  { href: '/about', label: 'About' },
] as const;

export const PRIMARY_NAV = [
  ...PRIMARY_NAV_LEFT,
  ...PRIMARY_NAV_RIGHT,
  { href: '/download', label: 'Download' },
] as const;

export const FOOTER_PRODUCT = [
  { href: '/features', label: 'Features' },
  { href: '/models', label: 'Model catalog' },
  { href: '/device-guide', label: 'Device guide' },
  { href: '/download', label: 'Download APK' },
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
