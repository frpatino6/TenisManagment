import { z } from 'zod';

const MASK_PATTERN = /^[•\u2022*]+$/;

export const WOMPI_PUB_KEY_PATTERN = /^(pub_test_|pub_prod_)[A-Za-z0-9_-]+$/;
export const WOMPI_INTEGRITY_KEY_PATTERN =
  /^((test|prod)_integrity_|integrity_(test|prod)_|prv_(test|prod)_)[A-Za-z0-9_-]+$/;
export const WOMPI_EVENTS_KEY_PATTERN = /^((test|prod)_events_|events_(test|prod)_)[A-Za-z0-9_-]+$/;

export function isMaskedOrEmptySecret(value: string | null | undefined): boolean {
  if (value === null || value === undefined) return true;
  const trimmed = value.trim();
  return trimmed === '' || MASK_PATTERN.test(trimmed);
}

function optionalWompiKey(pattern: RegExp, message: string) {
  return z
    .string()
    .trim()
    .nullish()
    .superRefine((value, ctx) => {
      if (isMaskedOrEmptySecret(value)) return;
      if (!pattern.test(value as string)) {
        ctx.addIssue({ code: z.ZodIssueCode.custom, message });
      }
    });
}

const booleanoSchema = (field: string) =>
  z.boolean({
    invalid_type_error: `${field} debe ser verdadero o falso`,
    required_error: `${field} debe ser verdadero o falso`,
  });

export const WompiConfigInputSchema = z
  .object({
    pubKey: optionalWompiKey(
      WOMPI_PUB_KEY_PATTERN,
      'La llave pública de Wompi no es válida. Debe comenzar con pub_test_ o pub_prod_.',
    ),
    integrityKey: optionalWompiKey(
      WOMPI_INTEGRITY_KEY_PATTERN,
      'La llave de integridad de Wompi no es válida. Debe comenzar con test_integrity_ o prod_integrity_.',
    ),
    eventsKey: optionalWompiKey(
      WOMPI_EVENTS_KEY_PATTERN,
      'La llave de eventos de Wompi no es válida. Debe comenzar con test_events_ o prod_events_.',
    ),
    isTest: booleanoSchema('isTest').optional(),
  })
  .passthrough();

export const TenantPaymentsInputSchema = z
  .object({
    enableOnlinePayments: booleanoSchema('enableOnlinePayments').optional(),
    activeProvider: z
      .enum(['wompi', 'stripe'], {
        errorMap: () => ({ message: 'El proveedor de pagos debe ser wompi o stripe' }),
      })
      .optional(),
    wompi: WompiConfigInputSchema.nullish(),
  })
  .passthrough();

export const PaymentSettingsPutSchema = z
  .object({
    pubKey: optionalWompiKey(
      WOMPI_PUB_KEY_PATTERN,
      'La llave pública de Wompi no es válida. Debe comenzar con pub_test_ o pub_prod_.',
    ),
    integrityKey: optionalWompiKey(
      WOMPI_INTEGRITY_KEY_PATTERN,
      'La llave de integridad de Wompi no es válida. Debe comenzar con test_integrity_ o prod_integrity_.',
    ),
    eventsKey: optionalWompiKey(
      WOMPI_EVENTS_KEY_PATTERN,
      'La llave de eventos de Wompi no es válida. Debe comenzar con test_events_ o prod_events_.',
    ),
    isTest: booleanoSchema('isTest').optional(),
    enableOnlinePayments: booleanoSchema('enableOnlinePayments').optional(),
  })
  .strict();

export interface WompiSettingsInput {
  pubKey?: string;
  integrityKey?: string;
  eventsKey?: string;
  isTest?: boolean;
}

export interface TenantPaymentSettingsInput {
  enableOnlinePayments?: boolean;
  activeProvider?: 'wompi' | 'stripe';
  wompi?: WompiSettingsInput;
}

export type TenantPaymentsConfigDto = z.infer<typeof TenantPaymentsInputSchema>;
export type PaymentSettingsPutDto = z.infer<typeof PaymentSettingsPutSchema>;

export function isSanitizedPaymentsEcho(payments: unknown): boolean {
  if (!payments || typeof payments !== 'object') return false;
  const record = payments as Record<string, unknown>;
  if (record.onlinePaymentsStatus !== undefined) return true;
  const wompi = record.wompi;
  return Boolean(
    wompi &&
      typeof wompi === 'object' &&
      typeof (wompi as Record<string, unknown>).configured === 'boolean',
  );
}

export function toPaymentSettingsInput(payments: TenantPaymentsConfigDto): TenantPaymentSettingsInput {
  const isEcho = isSanitizedPaymentsEcho(payments);
  return {
    enableOnlinePayments: isEcho ? undefined : payments.enableOnlinePayments,
    activeProvider: payments.activeProvider,
    wompi: payments.wompi
      ? {
          pubKey: payments.wompi.pubKey ?? undefined,
          integrityKey: payments.wompi.integrityKey ?? undefined,
          eventsKey: payments.wompi.eventsKey ?? undefined,
          isTest: payments.wompi.isTest ?? undefined,
        }
      : undefined,
  };
}

export function toPaymentSettingsInputFromPut(
  body: PaymentSettingsPutDto,
): TenantPaymentSettingsInput {
  return {
    enableOnlinePayments: body.enableOnlinePayments,
    wompi: {
      pubKey: body.pubKey ?? undefined,
      integrityKey: body.integrityKey ?? undefined,
      eventsKey: body.eventsKey ?? undefined,
      isTest: body.isTest ?? undefined,
    },
  };
}
