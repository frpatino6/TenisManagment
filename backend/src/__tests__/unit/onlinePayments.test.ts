/**
 * Un club solo cobra en línea si el flag está activo y tiene credenciales de Wompi completas.
 */
import { describe, it, expect } from '@jest/globals';
import {
  getOnlinePaymentsStatus,
  isOnlinePaymentsActive,
} from '../../application/services/onlinePayments';

const wompi = { pubKey: 'pub', eventsKey: 'e', integrityKey: 'i', isTest: true };

describe('isOnlinePaymentsActive', () => {
  it('es verdadero con flag, proveedor wompi y llaves completas', () => {
    expect(isOnlinePaymentsActive({ payments: { enableOnlinePayments: true, activeProvider: 'wompi', wompi } })).toBe(true);
  });

  it('es verdadero con llaves cifradas presentes', () => {
    expect(
      isOnlinePaymentsActive({
        payments: {
          enableOnlinePayments: true,
          activeProvider: 'wompi',
          wompi: { ...wompi, eventsKey: 'v1:iv:tag:cipher', integrityKey: 'v1:iv:tag:cipher' },
        },
      }),
    ).toBe(true);
  });

  it('es falso con el flag activo pero sin proveedor ni llaves', () => {
    expect(isOnlinePaymentsActive({ payments: { enableOnlinePayments: true } as never })).toBe(false);
  });

  it('es falso con llave pública vacía', () => {
    expect(
      isOnlinePaymentsActive({
        payments: { enableOnlinePayments: true, activeProvider: 'wompi', wompi: { ...wompi, pubKey: ' ' } },
      }),
    ).toBe(false);
  });

  it('es falso si falta eventsKey o integrityKey (pago manual)', () => {
    expect(
      isOnlinePaymentsActive({
        payments: {
          enableOnlinePayments: true,
          activeProvider: 'wompi',
          wompi: { ...wompi, eventsKey: '' },
        },
      }),
    ).toBe(false);
    expect(
      isOnlinePaymentsActive({
        payments: {
          enableOnlinePayments: true,
          activeProvider: 'wompi',
          wompi: { ...wompi, integrityKey: undefined },
        },
      }),
    ).toBe(false);
  });

  it('es falso con el flag apagado o sin config', () => {
    expect(isOnlinePaymentsActive({ payments: { enableOnlinePayments: false, activeProvider: 'wompi', wompi } })).toBe(false);
    expect(isOnlinePaymentsActive(undefined)).toBe(false);
  });
});

describe('getOnlinePaymentsStatus', () => {
  it('devuelve pending_configuration si está activo sin eventsKey', () => {
    expect(
      getOnlinePaymentsStatus({
        payments: {
          enableOnlinePayments: true,
          activeProvider: 'wompi',
          wompi: { ...wompi, eventsKey: undefined },
        },
      }),
    ).toBe('pending_configuration');
  });

  it('devuelve ready con llaves completas y disabled sin flag', () => {
    expect(
      getOnlinePaymentsStatus({ payments: { enableOnlinePayments: true, activeProvider: 'wompi', wompi } }),
    ).toBe('ready');
    expect(
      getOnlinePaymentsStatus({ payments: { enableOnlinePayments: false, activeProvider: 'wompi', wompi } }),
    ).toBe('disabled');
  });
});
