import { BookingType } from '../entities/Booking';

export interface ReminderBookingData {
  id: string;
  tenantId: string;
  studentId: string;
  professorId?: string;
  courtId?: string;
  serviceType: BookingType;
  price: number;
  startsAt: Date;
}

export interface ReminderBookingRepository {
  findDueForReminder(windowStart: Date, windowEnd: Date, limit: number): Promise<ReminderBookingData[]>;
  /** Reclamo atómico de una reserva confirmada sin recordatorio; false si otra ejecución ganó o dejó de estar confirmada. */
  claimForReminder(bookingId: string, claimedAt: Date): Promise<boolean>;
}
