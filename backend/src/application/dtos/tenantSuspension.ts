export const TENANT_SUSPENDED_CODE = 'TENANT_SUSPENDED' as const;

export const TENANT_SUSPENDED_MESSAGE = 'Este club está suspendido temporalmente' as const;

export interface TenantSuspendedErrorResponse {
  success: false;
  message: typeof TENANT_SUSPENDED_MESSAGE;
  code: typeof TENANT_SUSPENDED_CODE;
}

export function buildTenantSuspendedResponse(): TenantSuspendedErrorResponse {
  return {
    success: false,
    message: TENANT_SUSPENDED_MESSAGE,
    code: TENANT_SUSPENDED_CODE,
  };
}

export class TenantSuspendedError extends Error {
  readonly code = TENANT_SUSPENDED_CODE;
  readonly httpStatus = 403;

  constructor() {
    super(TENANT_SUSPENDED_MESSAGE);
    this.name = 'TenantSuspendedError';
  }
}
