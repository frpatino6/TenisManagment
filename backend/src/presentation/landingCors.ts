/** Origins of the public marketing site, which posts the demo request forms. */
const LANDING_ORIGINS: ReadonlySet<string> = new Set([
  'https://courthub.co',
  'https://www.courthub.co',
  'https://courthub-landing.web.app',
]);

export const isLandingFormRequest = (path: string, origin: string | undefined): boolean =>
  path.startsWith('/api/public/') && !!origin && LANDING_ORIGINS.has(origin);
