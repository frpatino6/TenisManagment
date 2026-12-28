import { CancellationActor } from '../../domain/entities/Booking';
import {
  BookingForbiddenError,
  BookingNotCancellableError,
  BookingNotFoundError,
} from '../../domain/errors/CancellationErrors';
import {
  BalanceSynchronizer,
  CancellableBooking,
  CancellationBookingRepository,
  CancellationPaymentRepository,
  CancellationPolicyRepository,
  CancellationScheduleRepository,
} from '../../domain/repositories/CancellationRepositories';
import { CancellationEvaluation, evaluateCancellation } from '../../domain/services/CancellationPolicy';
import { NotificationPort } from '../../domain/services/NotificationPort';
import { Logger } from '../../infrastructure/services/Logger';
import { clubNow } from '../../domain/services/ClubTime';

export type CancellationActorContext =
  | { type: 'student'; studentId: string }
  | { type: 'professor'; professorId: string }
  | { type: 'admin' };

export interface CancellationRequest {
  bookingId: string;
  tenantId: string;
  actor: CancellationActorContext;
  now?: Date;
}

export interface CancelBookingInput extends CancellationRequest {
  reason?: string;
}

export interface CancellationPreview {
  allowed: boolean;
  reason?: string;
  withinWindow: boolean;
  windowHours: number;
  paidAmount: number;
  refundAmount: number;
}

export interface CancelBookingResult {
  bookingId: string;
  status: 'cancelled';
  refundedAmount: number;
  withinWindow: boolean;
}

export interface CancelBookingDependencies {
  bookings: CancellationBookingRepository;
  payments: CancellationPaymentRepository;
  schedules: CancellationScheduleRepository;
  policies: CancellationPolicyRepository;
  balance: BalanceSynchronizer;
  notifications?: NotificationPort;
}

interface CancellationAssessment {
  booking: CancellableBooking;
  evaluation: CancellationEvaluation;
  windowHours: number;
  paidAmount: number;
  startsAt?: Date;
}

/**
 * Único punto donde se cancelan reservas. La transición a `cancelled` es atómica
 * y deja `refundStatus: 'pending'` cuando hay dinero por devolver; los pasos de
 * dinero son repetibles, así que una cancelación interrumpida se completa al
 * reintentar. Sin transacciones de Mongo.
 */
export class CancelBookingUseCase {
  private readonly logger = new Logger({ useCase: 'CancelBookingUseCase' });

  constructor(private readonly deps: CancelBookingDependencies) {}

  async preview(request: CancellationRequest): Promise<CancellationPreview> {
    const { evaluation, windowHours, paidAmount } = await this.assess(request);
    return {
      allowed: evaluation.allowed,
      ...(evaluation.reason && { reason: evaluation.reason }),
      withinWindow: evaluation.withinWindow,
      windowHours,
      paidAmount,
      refundAmount: evaluation.refundAmount,
    };
  }

  async execute(input: CancelBookingInput): Promise<CancelBookingResult> {
    const { booking, evaluation, paidAmount, startsAt } = await this.assess(input);

    if (!evaluation.allowed) {
      if (this.hasPendingRefund(booking)) {
        return this.settleMoney(booking, input, booking.refundedAmount ?? 0, evaluation.withinWindow);
      }
      throw new BookingNotCancellableError(evaluation.reason ?? 'La reserva no se puede cancelar');
    }

    const cancelledBy: CancellationActor = input.actor.type;
    const refundStatus = evaluation.refundAmount > 0 ? 'pending' : 'none';
    const modified = await this.deps.bookings.markCancelled(booking.id, input.tenantId, {
      cancelledBy,
      cancelledAt: input.now ?? new Date(),
      cancellationReason: input.reason,
      refundedAmount: evaluation.refundAmount,
      refundStatus,
    });

    if (!modified) {
      const current = await this.deps.bookings.findByIdAndTenant(input.bookingId, input.tenantId);
      if (current && this.hasPendingRefund(current)) {
        return this.settleMoney(current, input, current.refundedAmount ?? 0, evaluation.withinWindow);
      }
      throw new BookingNotCancellableError(
        current?.status === 'completed'
          ? 'No se puede cancelar una reserva completada'
          : 'La reserva ya está cancelada',
      );
    }

    this.notifyCancellation(booking, input, evaluation.refundAmount, startsAt);

    const releasedCharge = paidAmount === 0 ? booking.price : 0;
    const result = await this.settleMoney(
      booking,
      input,
      evaluation.refundAmount,
      evaluation.withinWindow,
      releasedCharge,
    );
    return result;
  }

  private async assess(request: CancellationRequest): Promise<CancellationAssessment> {
    const booking = await this.deps.bookings.findByIdAndTenant(request.bookingId, request.tenantId);
    if (!booking) {
      throw new BookingNotFoundError();
    }
    this.assertOwnership(booking, request.actor);

    const [windowHours, paidAmount, startsAt] = await Promise.all([
      this.deps.policies.getWindowHours(request.tenantId),
      this.deps.payments.sumPaidByBooking(booking.id),
      this.resolveStartsAt(booking),
    ]);
    const now = clubNow(request.now);
    const evaluation = evaluateCancellation({
      status: booking.status,
      startsAt: startsAt ?? now,
      now,
      windowHours,
      actor: request.actor.type,
      paidAmount,
    });
    return { booking, evaluation, windowHours, paidAmount, startsAt };
  }

  private assertOwnership(booking: CancellableBooking, actor: CancellationActorContext): void {
    if (actor.type === 'student' && booking.studentId !== actor.studentId) {
      throw new BookingForbiddenError();
    }
    if (actor.type === 'professor' && booking.professorId !== actor.professorId) {
      throw new BookingForbiddenError();
    }
  }

  private async resolveStartsAt(booking: CancellableBooking): Promise<Date | undefined> {
    if (booking.serviceType !== 'court_rental' && booking.scheduleId) {
      const scheduleStart = await this.deps.schedules.findStartTime(booking.scheduleId);
      if (scheduleStart) return scheduleStart;
    }
    return booking.bookingDate ?? (booking.createdAt && clubNow(booking.createdAt));
  }

  private hasPendingRefund(booking: CancellableBooking): boolean {
    return booking.status === 'cancelled' && booking.refundStatus === 'pending';
  }

  private async settleMoney(
    booking: CancellableBooking,
    input: CancelBookingInput,
    refundedAmount: number,
    withinWindow: boolean,
    releasedCharge = 0,
  ): Promise<CancelBookingResult> {
    const { payments, schedules, balance, bookings } = this.deps;

    await payments.cancelPendingByBooking(booking.id);
    if (refundedAmount > 0) {
      await payments.cancelPaidWalletByBooking(booking.id);
      await payments.convertPaidToBalanceCredit(booking.id);
    }

    if (booking.scheduleId) {
      await schedules.releaseIfBookedBy(booking.scheduleId, booking.studentId);
    }

    await balance.syncBalance(booking.studentId, input.tenantId);

    const creditedAmount = refundedAmount > 0 ? refundedAmount : releasedCharge;
    if (creditedAmount > 0) {
      await balance.recordRefund({
        studentId: booking.studentId,
        tenantId: input.tenantId,
        bookingId: booking.id,
        amount: creditedAmount,
      });
    }

    if (refundedAmount > 0) {
      await bookings.markRefundDone(booking.id);
    }

    this.logger.info('Reserva cancelada', {
      bookingId: booking.id,
      tenantId: input.tenantId,
      cancelledBy: input.actor.type,
      refundedAmount,
      withinWindow,
    });

    return { bookingId: booking.id, status: 'cancelled', refundedAmount, withinWindow };
  }

  /**
   * Aviso desacoplado: no espera el envío y registra el fallo sin afectar la
   * cancelación. Se dispara antes de `settleMoney` para que un fallo o
   * reintento de la liquidación no pierda el aviso; el monto devuelto ya es
   * conocido (`evaluation.refundAmount`) y no depende de `settleMoney`.
   */
  private notifyCancellation(
    booking: CancellableBooking,
    input: CancelBookingInput,
    refundedAmount: number,
    startsAt?: Date,
  ): void {
    const notifications = this.deps.notifications;
    if (!notifications) return;
    void notifications
      .sendBookingCancelled({
        bookingId: booking.id,
        tenantId: input.tenantId,
        studentId: booking.studentId,
        professorId: booking.professorId,
        courtId: booking.courtId,
        serviceType: booking.serviceType,
        startsAt,
        price: booking.price,
        refundedAmount,
        cancelledBy: input.actor.type,
        cancellationReason: input.reason,
      })
      .catch((error: unknown) => {
        this.logger.warn('No se pudo enviar el aviso de cancelación', {
          bookingId: booking.id,
          errorName: error instanceof Error ? error.name : String(error),
        });
      });
  }
}
