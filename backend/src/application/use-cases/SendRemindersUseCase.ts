import { ReminderBookingRepository } from '../../domain/repositories/ReminderBookingRepository';
import { NotificationPort } from '../../domain/services/NotificationPort';
import { clubNow } from '../../domain/services/ClubTime';
import { Logger } from '../../infrastructure/services/Logger';

export interface SendRemindersInput {
  now?: Date;
}

export interface SendRemindersResult {
  selected: number;
  claimed: number;
  sent: number;
  failed: number;
  skipped: number;
}

export interface SendRemindersDependencies {
  bookings: ReminderBookingRepository;
  notifications: NotificationPort;
}

const HOUR_MS = 60 * 60 * 1000;
const REMINDER_LEAD_HOURS = 24;
const REMINDER_WINDOW_DURATION_HOURS = 1;
const REMINDER_WINDOW_START_MS = (REMINDER_LEAD_HOURS - REMINDER_WINDOW_DURATION_HOURS) * HOUR_MS;
const REMINDER_WINDOW_END_MS = REMINDER_LEAD_HOURS * HOUR_MS;
const BATCH_LIMIT = 100;

/**
 * Envía recordatorios a reservas confirmadas cuyo inicio está a ~24 h. Cada
 * reserva se reclama de forma atómica (`reminderSentAt`) antes de enviar, así
 * que dos ejecuciones o instancias concurrentes envían un solo correo; un
 * envío fallido solo se registra y no interrumpe el lote.
 */
export class SendRemindersUseCase {
  private readonly logger = new Logger({ useCase: 'SendRemindersUseCase' });

  constructor(private readonly deps: SendRemindersDependencies) {}

  async execute(input: SendRemindersInput = {}): Promise<SendRemindersResult> {
    const now = clubNow(input.now);
    const windowStart = new Date(now.getTime() + REMINDER_WINDOW_START_MS);
    const windowEnd = new Date(now.getTime() + REMINDER_WINDOW_END_MS);

    const due = await this.deps.bookings.findDueForReminder(windowStart, windowEnd, BATCH_LIMIT);

    let claimed = 0;
    let sent = 0;
    let failed = 0;
    let skipped = 0;

    for (const booking of due) {
      const won = await this.deps.bookings.claimForReminder(booking.id, now);
      if (!won) {
        skipped += 1;
        continue;
      }
      claimed += 1;
      try {
        const delivery = await this.deps.notifications.sendBookingReminder({
          bookingId: booking.id,
          tenantId: booking.tenantId,
          studentId: booking.studentId,
          professorId: booking.professorId,
          courtId: booking.courtId,
          serviceType: booking.serviceType,
          startsAt: booking.startsAt,
          price: booking.price,
        });
        if (delivery === 'skipped') {
          skipped += 1;
        } else {
          sent += 1;
        }
      } catch (error) {
        failed += 1;
        this.logger.warn('No se pudo enviar el recordatorio de reserva', {
          bookingId: booking.id,
          errorName: error instanceof Error ? error.name : String(error),
        });
      }
    }

    this.logger.info('Recordatorios de reservas procesados', {
      selected: due.length,
      claimed,
      sent,
      failed,
      skipped,
    });
    return { selected: due.length, claimed, sent, failed, skipped };
  }
}
