import { isLandingFormRequest } from '../../presentation/landingCors';

describe('isLandingFormRequest', () => {
  it.each(['https://courthub.co', 'https://www.courthub.co', 'https://courthub-landing.web.app'])(
    'allows %s on the public forms',
    (origin) => {
      expect(isLandingFormRequest('/api/public/leads', origin)).toBe(true);
      expect(isLandingFormRequest('/api/public/calculator-leads', origin)).toBe(true);
    },
  );

  it('rejects the landing outside the public routes', () => {
    expect(isLandingFormRequest('/api/admin/leads', 'https://courthub.co')).toBe(false);
  });

  it('rejects other origins and missing origin', () => {
    expect(isLandingFormRequest('/api/public/leads', 'https://courthub.co.evil.com')).toBe(false);
    expect(isLandingFormRequest('/api/public/leads', undefined)).toBe(false);
  });
});
