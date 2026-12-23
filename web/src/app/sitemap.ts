import type { MetadataRoute } from 'next';
import { ALL_SITEMAP_ROUTES, SITE_URL } from '@/lib/site';

export default function sitemap(): MetadataRoute.Sitemap {
  const now = new Date('2026-12-23');
  return ALL_SITEMAP_ROUTES.map((route) => ({
    url: `${SITE_URL}${route}`,
    lastModified: now,
    changeFrequency: route === '' || route === '/models' ? 'weekly' : 'monthly',
    priority: route === '' ? 1 : route === '/download' || route === '/models' ? 0.9 : 0.7,
  }));
}
