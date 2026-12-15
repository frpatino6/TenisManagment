import { TenantConfig } from '../../infrastructure/database/models/TenantModel';

/**
 * Un club acepta pagos en línea solo si el flag está activo y tiene las
 * credenciales de Wompi. Con el flag sin credenciales el club opera como pago manual.
 */
export function isOnlinePaymentsActive(config?: TenantConfig): boolean {
  const payments = config?.payments;
  return (
    payments?.enableOnlinePayments === true &&
    payments.activeProvider === 'wompi' &&
    Boolean(payments.wompi?.pubKey?.trim())
  );
}
