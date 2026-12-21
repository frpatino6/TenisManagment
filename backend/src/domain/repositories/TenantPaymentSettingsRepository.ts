export interface StoredWompiSettings {
  pubKey?: string;
  integrityKey?: string;
  eventsKey?: string;
  isTest?: boolean;
}

export interface StoredPaymentsSettings {
  enableOnlinePayments?: boolean;
  activeProvider?: 'wompi' | 'stripe';
  wompi?: StoredWompiSettings;
  updatedAt?: Date;
  updatedBy?: string;
  [key: string]: unknown;
}

export interface TenantPaymentsSnapshot {
  tenantId: string;
  payments?: StoredPaymentsSettings;
}

export interface TenantPaymentSettingsRepository {
  findPaymentsById(tenantId: string): Promise<TenantPaymentsSnapshot | null>;
  updatePayments(
    tenantId: string,
    payments: StoredPaymentsSettings,
  ): Promise<TenantPaymentsSnapshot | null>;
}
