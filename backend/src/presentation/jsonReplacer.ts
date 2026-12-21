const SECRET_KEYS = new Set(['eventsKey', 'integrityKey', 'privateKey', 'joinCode']);

interface PaymentsConfig {
  enableOnlinePayments?: boolean;
  activeProvider?: 'wompi' | 'stripe';
  onlinePaymentsStatus?: string;
  wompi?: {
    pubKey?: string;
    eventsKey?: string;
    integrityKey?: string;
    configured?: boolean;
    isTest?: boolean;
  };
}

const hasValue = (value?: string): boolean => typeof value === 'string' && value.trim().length > 0;

/**
 * Oculta los secretos de pago del club en toda respuesta JSON y anuncia como
 * "pendiente de configurar" los clubes con Wompi activo sin todas las llaves,
 * para que solo ofrezcan pago manual.
 */
export function hideSecrets(key: string, value: unknown): unknown {
  if (SECRET_KEYS.has(key)) return undefined;

  if (key === 'payments' && value && !Array.isArray(value) && typeof value === 'object') {
    const payments = value as PaymentsConfig;
    if (typeof payments.wompi?.configured === 'boolean') {
      return value;
    }
    if (payments.enableOnlinePayments === true) {
      const providerOk = !payments.activeProvider || payments.activeProvider === 'wompi';
      const ready =
        providerOk &&
        hasValue(payments.wompi?.pubKey) &&
        hasValue(payments.wompi?.integrityKey) &&
        hasValue(payments.wompi?.eventsKey);
      return {
        ...payments,
        enableOnlinePayments: ready,
        onlinePaymentsStatus: ready ? 'ready' : 'pending_configuration',
      };
    }
  }

  return value;
}
