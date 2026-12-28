import { BookingStatus, BookingType, CancellationActor, RefundStatus } from '../entities/Booking';

export interface CancellableBooking {
  id: string;
  tenantId: string;
  studentId: string;
  professorId?: string;
  scheduleId?: string;
  courtId?: string;
  serviceType: BookingType;
  status: BookingStatus;
  price: number;
  bookingDate?: Date;
  createdAt?: Date;
  refundedAmount?: number;
  refundStatus?: RefundStatus;
}

export interface CancellationRecord {
  cancelledBy: CancellationActor;
  cancelledAt: Date;
  cancellationReason?: string;
  refundedAmount: number;
  refundStatus: RefundStatus;
}

export interface CancellationBookingRepository {
  findByIdAndTenant(bookingId: string, tenantId: string): Promise<CancellableBooking | null>;
  /** Transición atómica pending|confirmed -> cancelled; devuelve false si otra cancelación ganó. */
  markCancelled(bookingId: string, tenantId: string, record: CancellationRecord): Promise<boolean>;
  markRefundDone(bookingId: string): Promise<void>;
}

export interface CancellationPaymentRepository {
  sumPaidByBooking(bookingId: string): Promise<number>;
  cancelPendingByBooking(bookingId: string): Promise<void>;
  cancelPaidWalletByBooking(bookingId: string): Promise<void>;
  /** Desliga los pagos cash|card|transfer de la reserva para que cuenten como recarga de saldo. */
  convertPaidToBalanceCredit(bookingId: string): Promise<void>;
}

export interface CancellationScheduleRepository {
  findStartTime(scheduleId: string): Promise<Date | null>;
  releaseIfBookedBy(scheduleId: string, studentId: string): Promise<boolean>;
}

export interface CancellationPolicyRepository {
  getWindowHours(tenantId: string): Promise<number>;
}

export interface BookingRefund {
  studentId: string;
  tenantId: string;
  bookingId: string;
  amount: number;
}

export interface BalanceSynchronizer {
  syncBalance(studentId: string, tenantId: string): Promise<number>;
  recordRefund(refund: BookingRefund): Promise<void>;
}
