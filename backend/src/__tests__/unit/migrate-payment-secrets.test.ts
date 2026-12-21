import fs from 'fs';
import os from 'os';
import path from 'path';
import { describe, it, expect, afterEach } from '@jest/globals';
import {
  loadScriptEnv,
  migratePaymentSecrets,
} from '../../../scripts/migrate-payment-secrets';
import { config } from '../../infrastructure/config';
import {
  InvalidSecretsKeyError,
  MissingSecretsKeyError,
} from '../../infrastructure/services/SecretCipher';

describe('migrate-payment-secrets', () => {
  const originalEnv = { ...process.env };

  afterEach(() => {
    process.env = { ...originalEnv };
  });

  it('carga las variables desde un archivo .env antes de importar config', () => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'migrate-env-'));
    const envFile = path.join(dir, '.env');
    const key = 'a'.repeat(64);
    fs.writeFileSync(
      envFile,
      `PAYMENT_SECRETS_KEY=${key}\nMONGO_URI=mongodb://localhost:27017/migracion\n`,
    );
    delete process.env.PAYMENT_SECRETS_KEY;
    delete process.env.MONGO_URI;

    loadScriptEnv(envFile);

    expect(process.env.PAYMENT_SECRETS_KEY).toBe(key);
    expect(process.env.MONGO_URI).toBe('mongodb://localhost:27017/migracion');
    expect(typeof migratePaymentSecrets).toBe('function');
    fs.rmSync(dir, { recursive: true, force: true });
  });

  it('dry-run exige PAYMENT_SECRETS_KEY configurada y válida', async () => {
    const originalKey = config.payments.secretsKey;
    try {
      (config.payments as { secretsKey?: string }).secretsKey = undefined;
      await expect(migratePaymentSecrets(true)).rejects.toThrow(MissingSecretsKeyError);

      (config.payments as { secretsKey?: string }).secretsKey = 'clave-invalida';
      await expect(migratePaymentSecrets(true)).rejects.toThrow(InvalidSecretsKeyError);
    } finally {
      (config.payments as { secretsKey?: string }).secretsKey = originalKey;
    }
  });
});
