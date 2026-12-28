/**
 * Spec 006: SendRemindersUseCase con puertos mock (ventana ~24 h, reclamo
 * atómico, idempotencia entre ejecuciones, reservas canceladas y fallo de correo).
 */
import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import {
  SendRemindersDependencies,
  SendRemindersUseCase,
} from '../../application/use-cases/SendRemindersUseCase';
import { ReminderBookingData } from '../../domain/repositories/ReminderBookingRepository';
import { NotificationPort } from '../../domain/services/NotificationPort';
import { clubNow } from '../../domain/services/ClubTime';

const NOW = new Date('2026-12-15T10:00:00.000Z');
const HOUR_MS = 60 * 60 * 1000;
const base = clubNow(NOW).getTime();
const hoursFromNow = (hours: number) => new Date(base + hours * HOUR_MS);
const BATCH_LIMIT = 100;

const buildBooking = (overrides: Partial<ReminderBookingData> = {}): ReminderBookingData => ({
  id: 'booking-1',
  tenantId: 'tenant-1',
  studentId: 'student-1',
  professorId: 'professor-1',
  courtId: 'court-1',
  serviceType: 'individual_class',
  price: 50000,
  startsAt: hoursFromNow(23.5),
  ...overrides,
});

const buildDeps = () => {
  const deps = {
    bookings: {
      findDueForReminder: jest.fn<SendRemindersDependencies['bookings']['findDueForReminder']>(),
      claimForReminder: jest.fn<SendRemindersDependencies['bookings']['claimForReminder']>(),
    },
    notifications: {
      sendBookingReminder: jest.fn<NotificationPort['sendBookingReminder']>(),
      sendBookingCancelled: jest.fn<NotificationPort['sendBookingCancelled']>(),
    },
  };
  deps.bookings.findDueForReminder.mockResolvedValue([buildBooking()]);
  deps.bookings.claimForReminder.mockResolvedValue(true);
  deps.notifications.sendBookingReminder.mockResolvedValue('sent');
  return deps;
};

describe('SendRemindersUseCase', () => {
  let deps: ReturnType<typeof buildDeps>;
  let useCase: SendRemindersUseCase;

  beforeEach(() => {
    deps = buildDeps();
    useCase = new SendRemindersUseCase(deps);
  });

  describe('selección de ventana', () => {
    it('consulta reservas cuya clase empieza entre 23 y 24 horas después', async () => {
      await useCase.execute({ now: NOW });

      expect(deps.bookings.findDueForReminder).toHaveBeenCalledTimes(1);
      expect(deps.bookings.findDueForReminder).toHaveBeenCalledWith(
        hoursFromNow(23),
        hoursFromNow(24),
        BATCH_LIMIT,
      );
    });

    it('calcula la ventana desde la hora de pared del club', async () => {
      await useCase.execute({ now: NOW });

      const calledStart = deps.bookings.findDueForReminder.mock.calls[0]![0];
      expect(calledStart.getTime()).toBe(clubNow(NOW).getTime() + 23 * HOUR_MS);
    });

    it('no envía nada cuando no hay reservas en la ventana', async () => {
      deps.bookings.findDueForReminder.mockResolvedValue([]);

      const result = await useCase.execute({ now: NOW });

      expect(result).toEqual({ selected: 0, claimed: 0, sent: 0, failed: 0, skipped: 0 });
      expect(deps.bookings.claimForReminder).not.toHaveBeenCalled();
      expect(deps.notifications.sendBookingReminder).not.toHaveBeenCalled();
    });
  });

  describe('envío', () => {
    it('reclama y envía el recordatorio con los datos de la reserva', async () => {
      const result = await useCase.execute({ now: NOW });

      expect(deps.bookings.claimForReminder).toHaveBeenCalledWith('booking-1', clubNow(NOW));
      expect(deps.notifications.sendBookingReminder).toHaveBeenCalledTimes(1);
      expect(deps.notifications.sendBookingReminder).toHaveBeenCalledWith(
        expect.objectContaining({
          bookingId: 'booking-1',
          tenantId: 'tenant-1',
          studentId: 'student-1',
          professorId: 'professor-1',
          courtId: 'court-1',
          serviceType: 'individual_class',
          startsAt: hoursFromNow(23.5),
          price: 50000,
        }),
      );
      expect(result).toEqual({ selected: 1, claimed: 1, sent: 1, failed: 0, skipped: 0 });
    });

    it('envía un recordatorio por cada reserva reclamada', async () => {
      deps.bookings.findDueForReminder.mockResolvedValue([
        buildBooking(),
        buildBooking({ id: 'booking-2', studentId: 'student-2', startsAt: hoursFromNow(23.7) }),
        buildBooking({ id: 'booking-3', serviceType: 'court_rental', professorId: undefined }),
      ]);

      const result = await useCase.execute({ now: NOW });

      expect(result).toEqual({ selected: 3, claimed: 3, sent: 3, failed: 0, skipped: 0 });
      expect(deps.notifications.sendBookingReminder).toHaveBeenCalledTimes(3);
    });
  });

  describe('idempotencia', () => {
    it('dos ejecuciones seguidas envían un solo correo', async () => {
      deps.bookings.claimForReminder
        .mockResolvedValueOnce(true)
        .mockResolvedValueOnce(false);

      const first = await useCase.execute({ now: NOW });
      const second = await useCase.execute({ now: NOW });

      expect(first).toEqual({ selected: 1, claimed: 1, sent: 1, failed: 0, skipped: 0 });
      expect(second).toEqual({ selected: 1, claimed: 0, sent: 0, failed: 0, skipped: 1 });
      expect(deps.notifications.sendBookingReminder).toHaveBeenCalledTimes(1);
    });

    it('no reclama una reserva ya marcada como recordada', async () => {
      deps.bookings.claimForReminder.mockResolvedValue(false);

      const result = await useCase.execute({ now: NOW });

      expect(result.claimed).toBe(0);
      expect(result.skipped).toBe(1);
      expect(deps.notifications.sendBookingReminder).not.toHaveBeenCalled();
    });
  });

  describe('reservas canceladas', () => {
    it('no envía el recordatorio cuando el reclamo confirma que ya no está confirmada', async () => {
      deps.bookings.claimForReminder.mockResolvedValue(false);

      await useCase.execute({ now: NOW });

      expect(deps.notifications.sendBookingReminder).not.toHaveBeenCalled();
      expect(deps.notifications.sendBookingCancelled).not.toHaveBeenCalled();
    });
  });

  describe('tolerancia a fallos de correo', () => {
    it('cuenta el fallo, sigue con el lote y no interrumpe el job', async () => {
      deps.bookings.findDueForReminder.mockResolvedValue([
        buildBooking(),
        buildBooking({ id: 'booking-2', studentId: 'student-2' }),
      ]);
      deps.notifications.sendBookingReminder
        .mockRejectedValueOnce(new Error('SMTP caído'))
        .mockResolvedValueOnce(undefined);

      const result = await useCase.execute({ now: NOW });

      expect(result).toEqual({ selected: 2, claimed: 2, sent: 1, failed: 1, skipped: 0 });
      expect(deps.notifications.sendBookingReminder).toHaveBeenCalledTimes(2);
    });

    it('trata errores no Error como fallo registrado', async () => {
      deps.notifications.sendBookingReminder.mockRejectedValue('boom');

      const result = await useCase.execute({ now: NOW });

      expect(result.failed).toBe(1);
      expect(result.sent).toBe(0);
    });

    it('cuenta la omisión por correo ausente o inválido como skipped', async () => {
      deps.notifications.sendBookingReminder.mockResolvedValue('skipped');

      const result = await useCase.execute({ now: NOW });

      expect(result).toEqual({ selected: 1, claimed: 1, sent: 0, failed: 0, skipped: 1 });
    });
  });
});
