const SECRET_KEYS = new Set(['eventsKey', 'integrityKey', 'privateKey', 'joinCode']);

interface PaymentsConfig {
  enableOnlinePayments?: boolean;
  wompi?: { pubKey?: string; eventsKey?: string };
}

/**
 * Oculta los secretos de pago del club en toda respuesta JSON y anuncia como
 * "pendiente de configurar" los clubes con Wompi sin eventsKey, para que solo
 * ofrezcan pago manual.
 */
export function hideSecrets(key: string, value: unknown): unknown {
  if (SECRET_KEYS.has(key)) return undefined;

  if (key === 'payments' && value && !Array.isArray(value) && typeof value === 'object') {
    const payments = value as PaymentsConfig;
    if (payments.enableOnlinePayments && payments.wompi?.pubKey && !payments.wompi.eventsKey) {
      return {
        ...payments,
        enableOnlinePayments: false,
        onlinePaymentsStatus: 'pending_configuration',
      };
    }
  }

  return value;
}
