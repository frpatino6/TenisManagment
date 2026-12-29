/**
 * Spec 006: EmailNotificationAdapter con modelos y EmailService mock
 * (destinatarios, omisión por correo ausente o inválido y aviso al profesor).
 */
import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { EmailService } from '../../infrastructure/services/EmailService';
import { EmailNotificationAdapter } from '../../infrastructure/services/EmailNotificationAdapter';
import {
  BookingCancellationNotice,
  BookingReminderNotice,
  MatchPendingExpiredNotice,
} from '../../domain/services/NotificationPort';

jest.mock('../../infrastructure/database/models/StudentModel', () => ({
  StudentModel: { findById: jest.fn(), findOne: jest.fn() },
}));
jest.mock('../../infrastructure/database/models/ProfessorModel', () => ({
  ProfessorModel: { findById: jest.fn() },
}));
jest.mock('../../infrastructure/database/models/CourtModel', () => ({
  CourtModel: { findById: jest.fn() },
}));
jest.mock('../../infrastructure/database/models/TenantModel', () => ({
  TenantModel: { findById: jest.fn() },
}));
jest.mock('../../infrastructure/database/models/AuthUserModel', () => ({
  AuthUserModel: { findById: jest.fn() },
}));
jest.mock('../../infrastructure/services/EmailService');

const STARTS_AT = new Date('2026-12-16T10:00:00.000Z');

const buildCancellation = (overrides: Partial<BookingCancellationNotice> = {}): BookingCancellationNotice => ({
  bookingId: 'booking-1',
  tenantId: 'tenant-1',
  studentId: 'student-1',
  professorId: 'professor-1',
  courtId: 'court-1',
  serviceType: 'individual_class',
  startsAt: STARTS_AT,
  price: 50000,
  refundedAmount: 50000,
  cancelledBy: 'student',
  ...overrides,
});

const buildReminder = (overrides: Partial<BookingReminderNotice> = {}): BookingReminderNotice => ({
  bookingId: 'booking-1',
  tenantId: 'tenant-1',
  studentId: 'student-1',
  professorId: 'professor-1',
  courtId: 'court-1',
  serviceType: 'individual_class',
  startsAt: STARTS_AT,
  price: 50000,
  ...overrides,
});

const configureFindById = (mock: jest.Mock, doc: unknown): void => {
  mock.mockReturnValue({
    select: jest.fn().mockReturnValue({
      lean: jest.fn().mockResolvedValue(doc),
    }),
  });
};

const WINNER_ID = 'aaaaaaaaaaaaaaaaaaaaaaaa';
const LOSER_ID = 'bbbbbbbbbbbbbbbbbbbbbbbb';
const TENANT_ID = 'cccccccccccccccccccccccc';

const buildExpiredNotice = (
  overrides: Partial<MatchPendingExpiredNotice> = {},
): MatchPendingExpiredNotice => ({
  matchId: 'match-1',
  tenantId: TENANT_ID,
  winnerId: WINNER_ID,
  loserId: LOSER_ID,
  score: '6-2, 6-4',
  reportedAt: STARTS_AT,
  ...overrides,
});

describe('EmailNotificationAdapter', () => {
  let adapter: EmailNotificationAdapter;
  let emailService: jest.Mocked<EmailService>;
  const studentFindById = StudentModel.findById as unknown as jest.Mock;
  const studentFindOne = StudentModel.findOne as unknown as jest.Mock;
  const professorFindById = ProfessorModel.findById as unknown as jest.Mock;
  const courtFindById = CourtModel.findById as unknown as jest.Mock;
  const tenantFindById = TenantModel.findById as unknown as jest.Mock;
  const authUserFindById = AuthUserModel.findById as unknown as jest.Mock;

  beforeEach(() => {
    emailService = new EmailService() as unknown as jest.Mocked<EmailService>;
    emailService.sendBookingCancelledEmail = jest.fn().mockResolvedValue(true);
    emailService.sendBookingCancelledProfessorEmail = jest.fn().mockResolvedValue(true);
    emailService.sendBookingReminderEmail = jest.fn().mockResolvedValue(true);
    emailService.sendMatchPendingExpiredAdminEmail = jest.fn().mockResolvedValue(true);
    adapter = new EmailNotificationAdapter(emailService);
    configureFindById(studentFindById, { name: 'Ana', email: 'ana@test.com' });
    configureFindById(studentFindOne, { name: 'Ana' });
    configureFindById(professorFindById, { name: 'Profe Leo', email: 'profe@test.com' });
    configureFindById(courtFindById, { name: 'Cancha Central' });
    configureFindById(tenantFindById, { adminUserId: 'admin-1' });
    configureFindById(authUserFindById, { email: 'admin@test.com', name: 'Admin Club' });
  });

  describe('sendBookingCancelled', () => {
    it('envía el aviso al estudiante con fecha, cancha y devolución', async () => {
      await adapter.sendBookingCancelled(buildCancellation());

      expect(emailService.sendBookingCancelledEmail).toHaveBeenCalledTimes(1);
      expect(emailService.sendBookingCancelledEmail).toHaveBeenCalledWith(
        expect.objectContaining({
          to: 'ana@test.com',
          bookingId: 'booking-1',
          studentName: 'Ana',
          courtName: 'Cancha Central',
          startsAt: STARTS_AT,
          refundedAmount: 50000,
        }),
      );
    });

    it('avisa al profesor cuando quien cancela es el estudiante', async () => {
      await adapter.sendBookingCancelled(buildCancellation());

      expect(professorFindById).toHaveBeenCalledWith('professor-1');
      expect(emailService.sendBookingCancelledProfessorEmail).toHaveBeenCalledTimes(1);
      expect(emailService.sendBookingCancelledProfessorEmail).toHaveBeenCalledWith(
        expect.objectContaining({
          to: 'profe@test.com',
          professorName: 'Profe Leo',
          studentName: 'Ana',
        }),
      );
    });

    it('no avisa al profesor cuando cancela el club o el propio profesor', async () => {
      await adapter.sendBookingCancelled(buildCancellation({ cancelledBy: 'admin' }));

      expect(professorFindById).not.toHaveBeenCalled();
      expect(emailService.sendBookingCancelledProfessorEmail).not.toHaveBeenCalled();
      expect(emailService.sendBookingCancelledEmail).toHaveBeenCalledTimes(1);
    });

    it('omite el envío cuando el correo del estudiante falta', async () => {
      configureFindById(studentFindById, null);

      await adapter.sendBookingCancelled(buildCancellation());

      expect(emailService.sendBookingCancelledEmail).not.toHaveBeenCalled();
    });

    it('omite el envío cuando el correo del estudiante es inválido', async () => {
      configureFindById(studentFindById, { name: 'Ana', email: 'ana-sin-arroba' });

      await adapter.sendBookingCancelled(buildCancellation());

      expect(emailService.sendBookingCancelledEmail).not.toHaveBeenCalled();
    });

    it('omite el aviso al profesor cuando su correo es inválido', async () => {
      configureFindById(professorFindById, { name: 'Profe Leo', email: 'profe@test' });

      await adapter.sendBookingCancelled(buildCancellation());

      expect(emailService.sendBookingCancelledProfessorEmail).not.toHaveBeenCalled();
      expect(emailService.sendBookingCancelledEmail).toHaveBeenCalledTimes(1);
    });

    it('usa el nombre del tipo de reserva cuando no hay cancha asignada', async () => {
      await adapter.sendBookingCancelled(buildCancellation({ courtId: undefined }));

      expect(courtFindById).not.toHaveBeenCalled();
      expect(emailService.sendBookingCancelledEmail).toHaveBeenCalledWith(
        expect.objectContaining({ courtName: 'Cancha no asignada' }),
      );
    });

    it('delega el motivo de cancelación en la plantilla', async () => {
      await adapter.sendBookingCancelled(
        buildCancellation({ cancelledBy: 'admin', cancellationReason: 'Lluvia' }),
      );

      expect(emailService.sendBookingCancelledEmail).toHaveBeenCalledWith(
        expect.objectContaining({ cancellationReason: 'Lluvia' }),
      );
    });

    it('lanza cuando el envío del aviso al profesor falla', async () => {
      emailService.sendBookingCancelledProfessorEmail = jest.fn().mockResolvedValue(false);

      await expect(adapter.sendBookingCancelled(buildCancellation())).rejects.toThrow(
        'Fallo del envío del aviso de cancelación al profesor',
      );
    });

    it('intenta el aviso al profesor aunque el envío al estudiante falle', async () => {
      emailService.sendBookingCancelledEmail = jest.fn().mockResolvedValue(false);

      await expect(adapter.sendBookingCancelled(buildCancellation())).rejects.toThrow(
        'Fallo del envío del aviso de cancelación al estudiante',
      );

      expect(emailService.sendBookingCancelledProfessorEmail).toHaveBeenCalledTimes(1);
    });

    it('intenta ambos envíos y acumula ambos fallos en el error', async () => {
      emailService.sendBookingCancelledEmail = jest.fn().mockResolvedValue(false);
      emailService.sendBookingCancelledProfessorEmail = jest.fn().mockResolvedValue(false);

      await expect(adapter.sendBookingCancelled(buildCancellation())).rejects.toThrow(
        'Fallo del envío del aviso de cancelación al estudiante; '
          + 'Fallo del envío del aviso de cancelación al profesor',
      );

      expect(emailService.sendBookingCancelledEmail).toHaveBeenCalledTimes(1);
      expect(emailService.sendBookingCancelledProfessorEmail).toHaveBeenCalledTimes(1);
    });
  });

  describe('sendBookingReminder', () => {
    it('envía el recordatorio al estudiante con los datos de la clase', async () => {
      await adapter.sendBookingReminder(buildReminder());

      expect(professorFindById).not.toHaveBeenCalled();
      expect(emailService.sendBookingReminderEmail).toHaveBeenCalledTimes(1);
      expect(emailService.sendBookingReminderEmail).toHaveBeenCalledWith(
        expect.objectContaining({
          to: 'ana@test.com',
          studentName: 'Ana',
          courtName: 'Cancha Central',
          startsAt: STARTS_AT,
          price: 50000,
        }),
      );
    });

    it('omite el recordatorio cuando el correo del estudiante falta o es inválido', async () => {
      configureFindById(studentFindById, { name: 'Ana', email: '   ' });

      await expect(adapter.sendBookingReminder(buildReminder())).resolves.toBe('skipped');
      expect(emailService.sendBookingReminderEmail).not.toHaveBeenCalled();
    });

    it('devuelve sent cuando el envío del recordatorio sale bien', async () => {
      await expect(adapter.sendBookingReminder(buildReminder())).resolves.toBe('sent');
    });

    it('lanza cuando el envío del recordatorio falla', async () => {
      emailService.sendBookingReminderEmail = jest.fn().mockResolvedValue(false);

      await expect(adapter.sendBookingReminder(buildReminder())).rejects.toThrow(
        'Fallo del envío del recordatorio de reserva',
      );
    });
  });

  describe('sendMatchPendingExpired', () => {
    it('envía el aviso al administrador del club con nombres y marcador', async () => {
      const result = await adapter.sendMatchPendingExpired(buildExpiredNotice());

      expect(result).toBe('sent');
      expect(tenantFindById).toHaveBeenCalledWith(TENANT_ID);
      expect(emailService.sendMatchPendingExpiredAdminEmail).toHaveBeenCalledWith({
        to: 'admin@test.com',
        adminName: 'Admin Club',
        winnerName: 'Ana',
        loserName: 'Ana',
        score: '6-2, 6-4',
        reportedAt: STARTS_AT,
      });
    });

    it('usa Jugador como fallback cuando no encuentra el nombre del jugador', async () => {
      configureFindById(studentFindOne, null);

      await adapter.sendMatchPendingExpired(buildExpiredNotice());

      expect(emailService.sendMatchPendingExpiredAdminEmail).toHaveBeenCalledWith(
        expect.objectContaining({ winnerName: 'Jugador', loserName: 'Jugador' }),
      );
    });

    it('omite el envío cuando el club no tiene administrador o correo válido', async () => {
      configureFindById(authUserFindById, null);

      await expect(adapter.sendMatchPendingExpired(buildExpiredNotice())).resolves.toBe('skipped');
      expect(emailService.sendMatchPendingExpiredAdminEmail).not.toHaveBeenCalled();
    });

    it('omite el envío cuando el correo del administrador es inválido', async () => {
      configureFindById(authUserFindById, { email: 'admin-sin-arroba', name: 'Admin' });

      await expect(adapter.sendMatchPendingExpired(buildExpiredNotice())).resolves.toBe('skipped');
      expect(emailService.sendMatchPendingExpiredAdminEmail).not.toHaveBeenCalled();
    });

    it('lanza cuando el envío del correo falla', async () => {
      emailService.sendMatchPendingExpiredAdminEmail = jest.fn().mockResolvedValue(false);

      await expect(adapter.sendMatchPendingExpired(buildExpiredNotice())).rejects.toThrow(
        'Fallo del envío del aviso de partido vencido al administrador',
      );
    });
  });
});
