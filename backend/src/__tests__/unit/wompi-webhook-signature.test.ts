import { createHash } from 'crypto';
import { describe, it, expect, jest, afterEach } from '@jest/globals';
import { Request, Response } from 'express';
import { WompiAdapter } from '../../infrastructure/services/payment/adapters/WompiAdapter';
import { PaymentController } from '../../application/controllers/PaymentController';
import { WebhookSignatureError } from '../../domain/services/payment/PaymentGateway';
import { TenantDocument, TenantModel } from '../../infrastructure/database/models/TenantModel';
import { TransactionModel } from '../../infrastructure/database/models/TransactionModel';
import { hideSecrets } from '../../presentation/jsonReplacer';
import { SecretCipher } from '../../infrastructure/services/SecretCipher';
import { toSafeTenantConfig } from '../../application/mappers/tenantResponse';

const EVENTS_KEY = 'events_key';
const cipher = new SecretCipher();

const buildTenant = (eventsKey?: string) =>
  ({
    slug: 'club',
    config: {
      payments: {
        enableOnlinePayments: true,
        wompi: { pubKey: 'pub', integrityKey: 'int', eventsKey },
      },
    },
  }) as unknown as TenantDocument;

const transaction = { id: 'ext-1', status: 'APPROVED', amount_in_cents: 5000000, reference: 'TRX-1' };

const checksum = createHash('sha256')
  .update(`ext-1APPROVED50000001700000000${EVENTS_KEY}`)
  .digest('hex');

const event = (signature?: { checksum: string }) => ({
  data: { transaction },
  timestamp: 1700000000,
  signature,
});

describe('Wompi webhook signature', () => {
  const adapter = new WompiAdapter();

  afterEach(() => jest.restoreAllMocks());

  it('accepts a valid signature', async () => {
    const result = await adapter.validateTransaction(event({ checksum }), buildTenant(EVENTS_KEY));

    expect(result.status).toBe('APPROVED');
    expect(result.amount).toBe(50000);
  });

  it('decrypts an encrypted eventsKey stored in the tenant', async () => {
    const encryptedKey = cipher.encrypt(EVENTS_KEY);
    const tenant = buildTenant(encryptedKey);
    const result = await adapter.validateTransaction(event({ checksum }), tenant);

    expect(result.status).toBe('APPROVED');
    expect(result.amount).toBe(50000);
  });

  it.each([
    ['missing signature', event(), EVENTS_KEY],
    ['wrong checksum', event({ checksum: 'a'.repeat(64) }), EVENTS_KEY],
    ['short checksum', event({ checksum: 'abc' }), EVENTS_KEY],
    ['tenant without eventsKey', event({ checksum }), undefined],
  ])('rejects %s', async (_case, payload, key) => {
    await expect(adapter.validateTransaction(payload, buildTenant(key))).rejects.toThrow(
      WebhookSignatureError,
    );
  });

  it('webhook responds 401 and records nothing', async () => {
    const save = jest.fn();
    jest.spyOn(TransactionModel, 'findOne').mockResolvedValue({ tenantId: 't', save } as never);
    jest.spyOn(TenantModel, 'findById').mockResolvedValue(buildTenant(EVENTS_KEY) as never);
    const res = { status: jest.fn().mockReturnThis(), json: jest.fn(), type: jest.fn().mockReturnThis() };

    await new PaymentController(adapter).wompiWebhook(
      { body: event() } as Request,
      res as unknown as Response,
    );

    expect(res.status).toHaveBeenCalledWith(401);
    expect(save).not.toHaveBeenCalled();
  });
});

describe('club without eventsKey', () => {
  const serialize = (eventsKey?: string) =>
    JSON.parse(JSON.stringify(buildTenant(eventsKey).config, hideSecrets)).payments;

  it('is announced as pending configuration', () => {
    expect(serialize()).toMatchObject({
      enableOnlinePayments: false,
      onlinePaymentsStatus: 'pending_configuration',
    });
  });

  it('stays enabled with eventsKey, without exposing it', () => {
    const payments = serialize(EVENTS_KEY);

    expect(payments.enableOnlinePayments).toBe(true);
    expect(payments.onlinePaymentsStatus).toBe('ready');
    expect(payments.wompi).toEqual({ pubKey: 'pub' });
  });

  it('cannot start an online payment', async () => {
    await expect(
      new WompiAdapter().createPaymentIntent(100, 'COP', {} as never, buildTenant()),
    ).rejects.toThrow('pendiente de configurar');
  });
});

describe('hideSecrets over sanitized tenant config', () => {
  const serialize = (eventsKey?: string) => {
    const safe = toSafeTenantConfig(buildTenant(eventsKey).config);
    return JSON.parse(JSON.stringify({ config: safe }, hideSecrets)).config.payments;
  };

  it('keeps a ready club ready and configured', () => {
    expect(serialize(EVENTS_KEY)).toMatchObject({
      enableOnlinePayments: true,
      onlinePaymentsStatus: 'ready',
      wompi: { pubKey: 'pub', configured: true },
    });
  });

  it('keeps a club without eventsKey pending configuration', () => {
    expect(serialize()).toMatchObject({
      enableOnlinePayments: false,
      onlinePaymentsStatus: 'pending_configuration',
      wompi: { pubKey: 'pub', configured: false },
    });
  });
});
