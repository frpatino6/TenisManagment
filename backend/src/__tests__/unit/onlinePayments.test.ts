/**
 * Un club solo cobra en línea si el flag está activo y tiene credenciales de Wompi.
 */
import { describe, it, expect } from '@jest/globals';
import { isOnlinePaymentsActive } from '../../application/services/onlinePayments';

const wompi = { pubKey: 'pub', eventsKey: 'e', integrityKey: 'i', isTest: true };

describe('isOnlinePaymentsActive', () => {
  it('es verdadero con flag, proveedor wompi y llave pública', () => {
    expect(isOnlinePaymentsActive({ payments: { enableOnlinePayments: true, activeProvider: 'wompi', wompi } })).toBe(true);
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

  it('es falso con el flag apagado o sin config', () => {
    expect(isOnlinePaymentsActive({ payments: { enableOnlinePayments: false, activeProvider: 'wompi', wompi } })).toBe(false);
    expect(isOnlinePaymentsActive(undefined)).toBe(false);
  });
});
