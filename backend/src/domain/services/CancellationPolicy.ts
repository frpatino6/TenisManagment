import { BookingStatus, CancellationActor } from '../entities/Booking';

export const DEFAULT_CANCELLATION_WINDOW_HOURS = 24;
export const MIN_CANCELLATION_WINDOW_HOURS = 2;
export const MAX_CANCELLATION_WINDOW_HOURS = 72;

const MS_PER_HOUR = 60 * 60 * 1000;

export interface CancellationEvaluationInput {
  status: BookingStatus;
  startsAt: Date;
  now: Date;
  windowHours: number;
  actor: CancellationActor;
  paidAmount: number;
}

export interface CancellationEvaluation {
  allowed: boolean;
  reason?: string;
  refundAmount: number;
  withinWindow: boolean;
}

/**
 * Regla de cancelación sin acceso a datos. `withinWindow` es verdadero cuando
 * las horas restantes son mayores o iguales al plazo del club. El estudiante
 * solo recibe devolución dentro del plazo; profesor y admin siempre la reciben.
 */
export function evaluateCancellation(input: CancellationEvaluationInput): CancellationEvaluation {
  const { status, startsAt, now, windowHours, actor, paidAmount } = input;
  const msRemaining = startsAt.getTime() - now.getTime();
  const withinWindow = msRemaining >= windowHours * MS_PER_HOUR;

  if (status === 'cancelled') {
    return { allowed: false, reason: 'La reserva ya está cancelada', refundAmount: 0, withinWindow };
  }
  if (status === 'completed') {
    return { allowed: false, reason: 'No se puede cancelar una reserva completada', refundAmount: 0, withinWindow };
  }
  if (actor === 'student' && msRemaining <= 0) {
    return { allowed: false, reason: 'No se puede cancelar una reserva que ya comenzó', refundAmount: 0, withinWindow };
  }

  const refundable = actor !== 'student' || withinWindow;
  return { allowed: true, refundAmount: refundable ? Math.max(paidAmount, 0) : 0, withinWindow };
}

export function resolveWindowHours(configured?: number | null): number {
  return typeof configured === 'number' && Number.isFinite(configured)
    ? configured
    : DEFAULT_CANCELLATION_WINDOW_HOURS;
}
