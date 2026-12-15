export const MAX_ACTIVE_TENANTS_PER_STUDENT = 20;

export class TenantMembershipLimitError extends Error {
  constructor() {
    super(`Alcanzaste el máximo de ${MAX_ACTIVE_TENANTS_PER_STUDENT} clubes activos`);
    this.name = 'TenantMembershipLimitError';
  }
}
