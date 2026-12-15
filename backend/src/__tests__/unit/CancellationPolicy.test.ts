/**
 * Spec 004: regla pura de cancelación (plazo, actor, estado y devolución).
 */
import { describe, it, expect } from '@jest/globals';
import {
  CancellationEvaluationInput,
  evaluateCancellation,
  resolveWindowHours,
} from '../../domain/services/CancellationPolicy';

const NOW = new Date('2026-12-15T10:00:00.000Z');
const hoursFromNow = (hours: number) => new Date(NOW.getTime() + hours * 60 * 60 * 1000);

const build = (overrides: Partial<CancellationEvaluationInput> = {}): CancellationEvaluationInput => ({
  status: 'confirmed',
  startsAt: hoursFromNow(24),
  now: NOW,
  windowHours: 24,
  actor: 'student',
  paidAmount: 50000,
  ...overrides,
});

describe('CancellationPolicy', () => {
  describe('evaluateCancellation', () => {
    it('devuelve todo lo pagado al estudiante justo en el borde del plazo', () => {
      expect(evaluateCancellation(build())).toEqual({ allowed: true, refundAmount: 50000, withinWindow: true });
    });

    it('no devuelve nada al estudiante con un minuto menos que el plazo', () => {
      const result = evaluateCancellation(build({ startsAt: new Date(hoursFromNow(24).getTime() - 60 * 1000) }));
      expect(result).toEqual({ allowed: true, refundAmount: 0, withinWindow: false });
    });

    it('devuelve todo al estudiante cuando faltan más horas que el plazo', () => {
      const result = evaluateCancellation(build({ startsAt: hoursFromNow(48), windowHours: 72 }));
      expect(result.withinWindow).toBe(false);
      expect(result.refundAmount).toBe(0);
      expect(evaluateCancellation(build({ startsAt: hoursFromNow(48), windowHours: 2 })).refundAmount).toBe(50000);
    });

    it.each(['professor', 'admin'] as const)('%s siempre devuelve todo, incluso fuera del plazo', (actor) => {
      const result = evaluateCancellation(build({ actor, startsAt: hoursFromNow(1) }));
      expect(result).toEqual({ allowed: true, refundAmount: 50000, withinWindow: false });
    });

    it.each(['professor', 'admin'] as const)('%s puede cancelar una reserva que ya empezó', (actor) => {
      const result = evaluateCancellation(build({ actor, startsAt: hoursFromNow(-1) }));
      expect(result.allowed).toBe(true);
      expect(result.refundAmount).toBe(50000);
    });

    it('rechaza al estudiante cuando la reserva ya empezó', () => {
      const result = evaluateCancellation(build({ startsAt: hoursFromNow(-0.5) }));
      expect(result.allowed).toBe(false);
      expect(result.refundAmount).toBe(0);
      expect(result.reason).toBeDefined();
    });

    it('rechaza al estudiante cuando la reserva empieza exactamente ahora', () => {
      expect(evaluateCancellation(build({ startsAt: NOW })).allowed).toBe(false);
    });

    it.each(['student', 'professor', 'admin'] as const)('rechaza reservas completadas para %s', (actor) => {
      const result = evaluateCancellation(build({ actor, status: 'completed' }));
      expect(result).toMatchObject({ allowed: false, refundAmount: 0 });
    });

    it.each(['student', 'professor', 'admin'] as const)('rechaza reservas ya canceladas para %s', (actor) => {
      const result = evaluateCancellation(build({ actor, status: 'cancelled' }));
      expect(result).toMatchObject({ allowed: false, refundAmount: 0 });
    });

    it('sin pagos registrados la devolución es 0 aunque esté dentro del plazo', () => {
      const result = evaluateCancellation(build({ paidAmount: 0 }));
      expect(result).toEqual({ allowed: true, refundAmount: 0, withinWindow: true });
    });

    it('sin pagos registrados la cancelación fuera del plazo sigue permitida', () => {
      const result = evaluateCancellation(build({ paidAmount: 0, startsAt: hoursFromNow(3) }));
      expect(result).toEqual({ allowed: true, refundAmount: 0, withinWindow: false });
    });

    it('acepta reservas pendientes igual que confirmadas', () => {
      expect(evaluateCancellation(build({ status: 'pending' })).allowed).toBe(true);
    });
  });

  describe('resolveWindowHours', () => {
    it('usa 24 horas cuando el club no configuró plazo', () => {
      expect(resolveWindowHours(undefined)).toBe(24);
      expect(resolveWindowHours(null)).toBe(24);
    });

    it('respeta el plazo configurado', () => {
      expect(resolveWindowHours(48)).toBe(48);
    });
  });
});
