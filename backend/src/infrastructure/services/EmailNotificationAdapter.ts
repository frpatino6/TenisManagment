import { CourtDocument, CourtModel } from '../database/models/CourtModel';
import { ProfessorDocument, ProfessorModel } from '../database/models/ProfessorModel';
import { StudentDocument, StudentModel } from '../database/models/StudentModel';
import {
  BookingCancellationNotice,
  BookingReminderNotice,
  NotificationPort,
  ReminderDelivery,
} from '../../domain/services/NotificationPort';
import { EmailService } from './EmailService';
import { Logger } from './Logger';

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const COURT_NAME_FALLBACK = 'Cancha no asignada';

function isValidEmail(email: string | undefined): email is string {
  if (!email) return false;
  return EMAIL_PATTERN.test(email.trim());
}

/**
 * Implementa NotificationPort por correo: resuelve destinatarios y nombres en
 * Mongo, omite envíos sin correo válido y delega las plantillas en EmailService.
 */
export class EmailNotificationAdapter implements NotificationPort {
  private readonly logger = new Logger({ module: 'EmailNotificationAdapter' });

  constructor(private readonly emailService: EmailService = new EmailService()) {}

  async sendBookingCancelled(notice: BookingCancellationNotice): Promise<void> {
    const [student, professor, courtName] = await Promise.all([
      StudentModel.findById(notice.studentId).select('name email').lean<StudentDocument>(),
      this.resolveProfessor(notice),
      this.resolveCourtName(notice.courtId),
    ]);
    const studentEmail = student?.email;
    const failures: string[] = [];

    if (!isValidEmail(studentEmail)) {
      this.logger.warn('Aviso de cancelación omitido: correo del estudiante ausente o inválido', {
        bookingId: notice.bookingId,
      });
    } else {
      const delivered = await this.emailService.sendBookingCancelledEmail({
        to: studentEmail.trim(),
        bookingId: notice.bookingId,
        studentName: student?.name ?? 'Estudiante',
        courtName,
        startsAt: notice.startsAt,
        refundedAmount: notice.refundedAmount,
        cancellationReason: notice.cancellationReason,
      });
      if (!delivered) {
        failures.push('Fallo del envío del aviso de cancelación al estudiante');
      }
    }

    if (notice.cancelledBy === 'student' && professor) {
      const professorEmail = professor.email;
      if (!isValidEmail(professorEmail)) {
        this.logger.warn('Aviso al profesor omitido: correo ausente o inválido', {
          bookingId: notice.bookingId,
        });
      } else {
        const professorDelivered = await this.emailService.sendBookingCancelledProfessorEmail({
          to: professorEmail.trim(),
          bookingId: notice.bookingId,
          professorName: professor.name,
          studentName: student?.name ?? 'El estudiante',
          courtName,
          startsAt: notice.startsAt,
        });
        if (!professorDelivered) {
          failures.push('Fallo del envío del aviso de cancelación al profesor');
        }
      }
    }

    if (failures.length > 0) {
      throw new Error(failures.join('; '));
    }
  }

  async sendBookingReminder(notice: BookingReminderNotice): Promise<ReminderDelivery> {
    const [student, courtName] = await Promise.all([
      StudentModel.findById(notice.studentId).select('name email').lean<StudentDocument>(),
      this.resolveCourtName(notice.courtId),
    ]);
    const studentEmail = student?.email;

    if (!isValidEmail(studentEmail)) {
      this.logger.warn('Recordatorio omitido: correo del estudiante ausente o inválido', {
        bookingId: notice.bookingId,
      });
      return 'skipped';
    }

    const delivered = await this.emailService.sendBookingReminderEmail({
      to: studentEmail.trim(),
      bookingId: notice.bookingId,
      studentName: student?.name ?? 'Estudiante',
      courtName,
      startsAt: notice.startsAt,
      price: notice.price,
    });
    if (!delivered) {
      throw new Error('Fallo del envío del recordatorio de reserva');
    }
    return 'sent';
  }

  private async resolveProfessor(notice: BookingCancellationNotice): Promise<ProfessorDocument | null> {
    if (notice.cancelledBy !== 'student' || !notice.professorId) return null;
    return ProfessorModel.findById(notice.professorId).select('name email').lean<ProfessorDocument>();
  }

  private async resolveCourtName(courtId: string | undefined): Promise<string> {
    if (!courtId) return COURT_NAME_FALLBACK;
    const court = await CourtModel.findById(courtId).select('name').lean<CourtDocument>();
    return court?.name ?? COURT_NAME_FALLBACK;
  }
}
