import { TenantConfig } from '../../infrastructure/database/models/TenantModel';

export type OnlinePaymentsStatus = 'ready' | 'pending_configuration' | 'disabled';

interface WompiStoredKeys {
  pubKey?: string;
  integrityKey?: string;
  eventsKey?: string;
  isTest?: boolean;
}

interface PaymentsStoredConfig {
  enableOnlinePayments?: boolean;
  activeProvider?: 'wompi' | 'stripe';
  wompi?: WompiStoredKeys;
}

const hasValue = (value?: string): boolean => typeof value === 'string' && value.trim().length > 0;

export function isWompiConfigured(wompi?: WompiStoredKeys | null): boolean {
  return Boolean(
    wompi &&
      hasValue(wompi.pubKey) &&
      hasValue(wompi.integrityKey) &&
      hasValue(wompi.eventsKey),
  );
}

export function getPaymentsStatus(payments?: PaymentsStoredConfig | null): OnlinePaymentsStatus {
  if (payments?.enableOnlinePayments !== true) return 'disabled';
  if (payments.activeProvider && payments.activeProvider !== 'wompi') return 'disabled';
  return isWompiConfigured(payments.wompi) ? 'ready' : 'pending_configuration';
}

export function getOnlinePaymentsStatus(config?: TenantConfig | null): OnlinePaymentsStatus {
  return getPaymentsStatus(config?.payments as PaymentsStoredConfig | undefined);
}

/**
 * Un club acepta pagos en línea solo si el flag está activo y tiene las
 * credenciales de Wompi completas. Con el flag sin credenciales el club opera
 * como pago manual.
 */
export function isOnlinePaymentsActive(config?: TenantConfig): boolean {
  return getOnlinePaymentsStatus(config) === 'ready';
}
