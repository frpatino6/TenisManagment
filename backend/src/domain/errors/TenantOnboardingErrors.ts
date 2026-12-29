export const ONBOARDING_MISSING_STEP_LABELS = {
  profile: 'perfil',
  hours: 'horarios',
  courts: 'canchas',
  pricing: 'precios',
} as const;

export type RequiredOnboardingStep = keyof typeof ONBOARDING_MISSING_STEP_LABELS;

export class TenantOnboardingIncompleteError extends Error {
  readonly code = 'TENANT_ONBOARDING_INCOMPLETE';
  readonly httpStatus = 403;
  readonly missingSteps: string[];

  constructor(missingSteps: string[] = []) {
    const message = missingSteps.length > 0
      ? `El club no está configurado completamente. Faltan: ${missingSteps.join(', ')}`
      : 'El club no está configurado completamente';
    super(message);
    this.name = 'TenantOnboardingIncompleteError';
    this.missingSteps = missingSteps;
  }
}
