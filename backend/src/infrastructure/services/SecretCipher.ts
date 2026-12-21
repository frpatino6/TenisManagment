import { createCipheriv, createDecipheriv, randomBytes } from 'crypto';
import { config } from '../config';

const ALGORITHM = 'aes-256-gcm';
const IV_LENGTH = 12;
const TAG_LENGTH = 16;
const VERSION_PREFIX = 'v1:';
const BASE64_PATTERN = /^[A-Za-z0-9+/]+={0,2}$/;

export class MissingSecretsKeyError extends Error {
  constructor() {
    super('Falta configurar PAYMENT_SECRETS_KEY para cifrar o descifrar secretos de pago');
    this.name = 'MissingSecretsKeyError';
  }
}

export class InvalidSecretsKeyError extends Error {
  constructor() {
    super('PAYMENT_SECRETS_KEY debe ser una clave de 32 bytes en hexadecimal o base64');
    this.name = 'InvalidSecretsKeyError';
  }
}

export class SecretDecryptionError extends Error {
  constructor() {
    super('No se pudo descifrar el secreto de pago');
    this.name = 'SecretDecryptionError';
  }
}

export function parseSecretKey(raw?: string): Buffer | null {
  const trimmed = raw?.trim();
  if (!trimmed) return null;
  if (/^[0-9a-fA-F]{64}$/.test(trimmed)) return Buffer.from(trimmed, 'hex');
  if (BASE64_PATTERN.test(trimmed)) {
    const decoded = Buffer.from(trimmed, 'base64');
    if (decoded.length === 32) return decoded;
  }
  if (Buffer.byteLength(trimmed, 'utf8') === 32) return Buffer.from(trimmed, 'utf8');
  throw new InvalidSecretsKeyError();
}

export function isValidSecretsKey(raw: string): boolean {
  try {
    return parseSecretKey(raw) !== null;
  } catch {
    return false;
  }
}

export class SecretCipher {
  constructor(private readonly keyOverride?: string | Buffer) {}

  private getKey(): Buffer {
    if (Buffer.isBuffer(this.keyOverride)) return this.keyOverride;
    const key = parseSecretKey(this.keyOverride ?? config.payments.secretsKey);
    if (!key) throw new MissingSecretsKeyError();
    return key;
  }

  assertKeyConfigured(): void {
    this.getKey();
  }

  encrypt(plainText: string): string {
    const iv = randomBytes(IV_LENGTH);
    const cipher = createCipheriv(ALGORITHM, this.getKey(), iv);
    const ciphertext = Buffer.concat([cipher.update(plainText, 'utf8'), cipher.final()]);
    const tag = cipher.getAuthTag();
    return `${VERSION_PREFIX}${iv.toString('base64')}:${tag.toString('base64')}:${ciphertext.toString('base64')}`;
  }

  decrypt(payload: string): string {
    if (typeof payload !== 'string' || !payload.startsWith(VERSION_PREFIX)) {
      throw new SecretDecryptionError();
    }
    const parts = payload.split(':');
    if (parts.length !== 4) throw new SecretDecryptionError();

    const iv = Buffer.from(parts[1], 'base64');
    const tag = Buffer.from(parts[2], 'base64');
    const ciphertext = Buffer.from(parts[3], 'base64');
    if (iv.length !== IV_LENGTH || tag.length !== TAG_LENGTH) throw new SecretDecryptionError();

    const key = this.getKey();
    try {
      const decipher = createDecipheriv(ALGORITHM, key, iv);
      decipher.setAuthTag(tag);
      return Buffer.concat([decipher.update(ciphertext), decipher.final()]).toString('utf8');
    } catch {
      throw new SecretDecryptionError();
    }
  }

  isEncrypted(value?: string): boolean {
    return typeof value === 'string' && value.startsWith(VERSION_PREFIX);
  }
}
