import { TenantConfig } from '../../infrastructure/database/models/TenantModel';
import { getOnlinePaymentsStatus, isWompiConfigured } from '../services/onlinePayments';

type SafeWompiConfig = {
  pubKey?: string;
  isTest: boolean;
  configured: boolean;
};

type SafePaymentsConfig = Omit<NonNullable<TenantConfig['payments']>, 'wompi'> & {
  enableOnlinePayments: boolean;
  onlinePaymentsStatus: 'ready' | 'pending_configuration' | 'disabled';
  wompi?: SafeWompiConfig;
};

export type SafeTenantConfig = Omit<TenantConfig, 'payments'> & {
  payments?: SafePaymentsConfig;
};

function toPlainConfig(config: TenantConfig): Record<string, unknown> {
  const maybeDocument = config as unknown as { toObject?: () => Record<string, unknown> };
  return typeof maybeDocument.toObject === 'function'
    ? maybeDocument.toObject()
    : { ...(config as unknown as Record<string, unknown>) };
}

export function toSafeTenantConfig(config?: TenantConfig | null): SafeTenantConfig | undefined {
  if (!config) return undefined;

  const base = toPlainConfig(config);
  const status = getOnlinePaymentsStatus(config);
  const payments = config.payments;
  if (!payments) {
    return { ...base, payments: undefined } as SafeTenantConfig;
  }

  const wompi = payments.wompi;
  const safePayments: SafePaymentsConfig = {
    ...payments,
    enableOnlinePayments: status === 'ready',
    onlinePaymentsStatus: status,
    wompi: wompi
      ? {
          pubKey: wompi.pubKey,
          isTest: Boolean(wompi.isTest),
          configured: isWompiConfigured(wompi),
        }
      : undefined,
  };

  return { ...base, payments: safePayments } as SafeTenantConfig;
}
