import { describe, it, expect } from '@jest/globals';
import {
  SecretCipher,
  MissingSecretsKeyError,
  SecretDecryptionError,
  InvalidSecretsKeyError,
} from '../../infrastructure/services/SecretCipher';

const KEY_HEX = '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';
const OTHER_KEY = 'ffeeddccbbaa99887766554433221100ffeeddccbbaa99887766554433221100';
const KEY_BASE64 = Buffer.from(KEY_HEX, 'hex').toString('base64');

describe('SecretCipher', () => {
  it('cifra y descifra con ida y vuelta (hex y base64)', () => {
    const text = 'test_integrity_secret_123';
    const hexCipher = new SecretCipher(KEY_HEX);
    const base64Cipher = new SecretCipher(KEY_BASE64);

    const encrypted = hexCipher.encrypt(text);
    expect(encrypted.startsWith('v1:')).toBe(true);
    expect(encrypted.split(':')).toHaveLength(4);
    expect(encrypted).not.toContain(text);
    expect(hexCipher.decrypt(encrypted)).toBe(text);
    expect(base64Cipher.decrypt(encrypted)).toBe(text);
  });

  it('genera un IV distinto en cada cifrado', () => {
    const cipher = new SecretCipher(KEY_HEX);
    const first = cipher.encrypt('mismo-secreto');
    const second = cipher.encrypt('mismo-secreto');

    expect(first).not.toBe(second);
    expect(first.split(':')[1]).not.toBe(second.split(':')[1]);
    expect(cipher.decrypt(first)).toBe('mismo-secreto');
    expect(cipher.decrypt(second)).toBe('mismo-secreto');
  });

  it('falla con clave incorrecta', () => {
    const encrypted = new SecretCipher(KEY_HEX).encrypt('secreto');
    expect(() => new SecretCipher(OTHER_KEY).decrypt(encrypted)).toThrow(SecretDecryptionError);
  });

  it('falla con dato corrupto o formato inválido', () => {
    const cipher = new SecretCipher(KEY_HEX);
    const encrypted = cipher.encrypt('secreto');
    const parts = encrypted.split(':');

    expect(() => cipher.decrypt('texto-plano')).toThrow(SecretDecryptionError);
    expect(() => cipher.decrypt('v1:a:b:c')).toThrow(SecretDecryptionError);
    expect(() => cipher.decrypt(`${parts[0]}:${parts[1]}:${parts[2]}:AAAA`)).toThrow(
      SecretDecryptionError,
    );
  });

  it('lanza error propio si falta la clave o es inválida', () => {
    const cipher = new SecretCipher('');
    expect(() => cipher.encrypt('secreto')).toThrow(MissingSecretsKeyError);
    expect(() => new SecretCipher('corta').encrypt('secreto')).toThrow(InvalidSecretsKeyError);
    expect(() => cipher.decrypt('v1:a:b:c')).toThrow(SecretDecryptionError);
  });

  it('usa config.payments.secretsKey por defecto', () => {
    const cipher = new SecretCipher();
    const encrypted = cipher.encrypt('desde-config');
    expect(cipher.decrypt(encrypted)).toBe('desde-config');
  });
});
