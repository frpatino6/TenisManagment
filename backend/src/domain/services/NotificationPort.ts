import { BookingType, CancellationActor } from '../entities/Booking';

export interface BookingCancellationNotice {
  bookingId: string;
  tenantId: string;
  studentId: string;
  professorId?: string;
  courtId?: string;
  serviceType: BookingType;
  startsAt?: Date;
  price: number;
  refundedAmount: number;
  cancelledBy: CancellationActor;
  cancellationReason?: string;
}

export interface BookingReminderNotice {
  bookingId: string;
  tenantId: string;
  studentId: string;
  professorId?: string;
  courtId?: string;
  serviceType: BookingType;
  startsAt: Date;
  price: number;
}

export interface MatchPendingExpiredNotice {
  matchId: string;
  tenantId: string;
  winnerId: string;
  loserId: string;
  score: string;
  reportedAt: Date;
}

export interface NotificationPort {
  sendBookingCancelled(notice: BookingCancellationNotice): Promise<void>;
  /** 'skipped' cuando se omite el envío (correo ausente o inválido); lanza en fallo de envío. */
  sendBookingReminder(notice: BookingReminderNotice): Promise<ReminderDelivery>;
  /** 'skipped' cuando el club no tiene admin con correo válido; lanza en fallo de envío. */
  sendMatchPendingExpired(notice: MatchPendingExpiredNotice): Promise<ReminderDelivery>;
}

export type ReminderDelivery = 'sent' | 'skipped';
