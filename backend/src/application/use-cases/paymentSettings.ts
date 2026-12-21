import { SecretCipher } from '../../infrastructure/services/SecretCipher';
import { Logger } from '../../infrastructure/services/Logger';
import { MongoTenantPaymentSettingsRepository } from '../../infrastructure/repositories/MongoTenantPaymentSettingsRepository';
import { MongoAuditLogRepository } from '../../infrastructure/repositories/MongoAuditLogRepository';
import {
  StoredPaymentsSettings,
  StoredWompiSettings,
  TenantPaymentSettingsRepository,
} from '../../domain/repositories/TenantPaymentSettingsRepository';
import { AuditLogRepository } from '../../domain/repositories/AuditLogRepository';
import {
  TenantPaymentsInputSchema,
  TenantPaymentSettingsInput,
  isMaskedOrEmptySecret,
  toPaymentSettingsInput,
} from '../dtos/paymentSettings';
import {
  OnlinePaymentsStatus,
  getPaymentsStatus,
  isWompiConfigured,
} from '../services/onlinePayments';

export interface TenantPaymentStatusDto {
  configured: boolean;
  isTest: boolean;
  enabled: boolean;
  status: OnlinePaymentsStatus;
}

export class PaymentSettingsValidationError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'PaymentSettingsValidationError';
  }
}

export class PaymentTenantNotFoundError extends Error {
  constructor() {
    super('Tenant no encontrado');
    this.name = 'PaymentTenantNotFoundError';
  }
}

interface PaymentSettingsUseCaseDeps {
  repository?: TenantPaymentSettingsRepository;
  cipher?: SecretCipher;
  audit?: AuditLogRepository;
}

const logger = new Logger({ module: 'PaymentSettingsUseCases' });

function cleanKey(value?: string | null): string | undefined {
  if (isMaskedOrEmptySecret(value)) return undefined;
  return (value as string).trim();
}

export function assertCanActivateOnlinePayments(
  input: TenantPaymentSettingsInput,
  current?: StoredPaymentsSettings | null,
): void {
  if (input.enableOnlinePayments !== true) return;

  const activeProvider = input.activeProvider ?? current?.activeProvider ?? 'wompi';
  if (activeProvider !== 'wompi') {
    throw new PaymentSettingsValidationError(
      'Por ahora solo está disponible Wompi para el cobro online.',
    );
  }

  const currentWompi = current?.wompi;
  const wompi: StoredWompiSettings = {
    pubKey: cleanKey(input.wompi?.pubKey) ?? currentWompi?.pubKey,
    integrityKey: cleanKey(input.wompi?.integrityKey) ?? currentWompi?.integrityKey,
    eventsKey: cleanKey(input.wompi?.eventsKey) ?? currentWompi?.eventsKey,
    isTest: input.wompi?.isTest ?? currentWompi?.isTest ?? false,
  };
  if (!isWompiConfigured(wompi)) {
    throw new PaymentSettingsValidationError(
      'Para activar el cobro online debes guardar las tres llaves de Wompi: pública, integridad y eventos.',
    );
  }
}

function buildStatus(payments?: StoredPaymentsSettings | null): TenantPaymentStatusDto {
  const status = getPaymentsStatus(payments);
  return {
    configured: isWompiConfigured(payments?.wompi),
    isTest: Boolean(payments?.wompi?.isTest),
    enabled: status === 'ready',
    status,
  };
}

export class GetTenantPaymentStatus {
  private readonly repository: TenantPaymentSettingsRepository;

  constructor(deps: PaymentSettingsUseCaseDeps = {}) {
    this.repository = deps.repository ?? new MongoTenantPaymentSettingsRepository();
  }

  async execute(tenantId: string): Promise<TenantPaymentStatusDto> {
    const snapshot = await this.repository.findPaymentsById(tenantId);
    if (!snapshot) throw new PaymentTenantNotFoundError();
    return buildStatus(snapshot.payments);
  }
}

export class UpdateTenantPaymentSettings {
  private readonly repository: TenantPaymentSettingsRepository;
  private readonly cipher: SecretCipher;
  private readonly audit: AuditLogRepository;

  constructor(deps: PaymentSettingsUseCaseDeps = {}) {
    this.repository = deps.repository ?? new MongoTenantPaymentSettingsRepository();
    this.cipher = deps.cipher ?? new SecretCipher();
    this.audit = deps.audit ?? new MongoAuditLogRepository();
  }

  async execute(
    tenantId: string,
    actorId: string,
    rawInput: TenantPaymentSettingsInput,
  ): Promise<TenantPaymentStatusDto> {
    const parsed = TenantPaymentsInputSchema.safeParse(rawInput ?? {});
    if (!parsed.success) {
      throw new PaymentSettingsValidationError(
        parsed.error.issues[0]?.message ?? 'Los datos de cobro online no son válidos',
      );
    }

    const snapshot = await this.repository.findPaymentsById(tenantId);
    if (!snapshot) throw new PaymentTenantNotFoundError();

    const input = toPaymentSettingsInput(parsed.data);
    const current = snapshot.payments ?? {};
    const currentWompi = current.wompi ?? {};
    const changedFields = this.collectChangedFields(current, input);

    const pubKeyInput = cleanKey(input.wompi?.pubKey);
    const integrityInput = cleanKey(input.wompi?.integrityKey);
    const eventsInput = cleanKey(input.wompi?.eventsKey);

    const nextWompi: StoredWompiSettings = {
      pubKey: pubKeyInput ?? currentWompi.pubKey,
      integrityKey: integrityInput
        ? this.cipher.encrypt(integrityInput)
        : this.reencryptIfNeeded(currentWompi.integrityKey),
      eventsKey: eventsInput
        ? this.cipher.encrypt(eventsInput)
        : this.reencryptIfNeeded(currentWompi.eventsKey),
      isTest: input.wompi?.isTest ?? currentWompi.isTest ?? false,
    };

    const enableOnlinePayments =
      input.enableOnlinePayments ?? current.enableOnlinePayments ?? false;
    const activeProvider = input.activeProvider ?? current.activeProvider ?? 'wompi';

    const payments: StoredPaymentsSettings = {
      ...current,
      enableOnlinePayments,
      activeProvider,
      wompi: nextWompi,
      updatedAt: new Date(),
      updatedBy: actorId,
    };

    assertCanActivateOnlinePayments({ ...input, activeProvider }, current);

    const updated = await this.repository.updatePayments(tenantId, payments);
    if (!updated) throw new PaymentTenantNotFoundError();

    await this.recordAudit(actorId, tenantId, changedFields, updated.payments);
    return buildStatus(updated.payments);
  }

  private reencryptIfNeeded(value?: string): string | undefined {
    if (!value || this.cipher.isEncrypted(value)) return value;
    return this.cipher.encrypt(value);
  }

  private collectChangedFields(
    current: StoredPaymentsSettings,
    input: TenantPaymentSettingsInput,
  ): string[] {
    const changed: string[] = [];
    if (cleanKey(input.wompi?.pubKey)) changed.push('pubKey');
    if (cleanKey(input.wompi?.integrityKey)) changed.push('integrityKey');
    if (cleanKey(input.wompi?.eventsKey)) changed.push('eventsKey');
    if (
      input.wompi?.isTest !== undefined &&
      input.wompi.isTest !== Boolean(current.wompi?.isTest)
    ) {
      changed.push('isTest');
    }
    if (
      input.enableOnlinePayments !== undefined &&
      input.enableOnlinePayments !== Boolean(current.enableOnlinePayments)
    ) {
      changed.push('enableOnlinePayments');
    }
    if (
      input.activeProvider !== undefined &&
      input.activeProvider !== (current.activeProvider ?? 'wompi')
    ) {
      changed.push('activeProvider');
    }
    return changed;
  }

  private async recordAudit(
    actorId: string,
    tenantId: string,
    changedFields: string[],
    payments?: StoredPaymentsSettings,
  ): Promise<void> {
    try {
      const status = getPaymentsStatus(payments);
      await this.audit.create({
        actorId,
        action: 'tenant.payment_settings_updated',
        targetType: 'tenant',
        targetId: tenantId,
        meta: {
          changedFields,
          configured: isWompiConfigured(payments?.wompi),
          enabled: status === 'ready',
          status,
        },
      });
    } catch (error) {
      logger.error('Error registrando auditoría de configuración de pagos', {
        tenantId,
        error: error instanceof Error ? error.message : String(error),
      });
    }
  }
}
