import { Types } from 'mongoose';
import { AuthUserDocument, AuthUserModel } from '../database/models/AuthUserModel';
import { CourtDocument, CourtModel } from '../database/models/CourtModel';
import { ProfessorDocument, ProfessorModel } from '../database/models/ProfessorModel';
import { StudentDocument, StudentModel } from '../database/models/StudentModel';
import { TenantDocument, TenantModel } from '../database/models/TenantModel';
import {
  BookingCancellationNotice,
  BookingReminderNotice,
  MatchPendingExpiredNotice,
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

  async sendMatchPendingExpired(notice: MatchPendingExpiredNotice): Promise<ReminderDelivery> {
    const [admin, winnerName, loserName] = await Promise.all([
      this.resolveClubAdmin(notice.tenantId),
      this.resolvePlayerName(notice.winnerId),
      this.resolvePlayerName(notice.loserId),
    ]);
    const adminEmail = admin?.email;

    if (!isValidEmail(adminEmail)) {
      this.logger.warn('Aviso de partido vencido omitido: administrador del club sin correo válido', {
        matchId: notice.matchId,
        tenantId: notice.tenantId,
      });
      return 'skipped';
    }

    const delivered = await this.emailService.sendMatchPendingExpiredAdminEmail({
      to: adminEmail.trim(),
      adminName: admin?.name?.trim() || 'Administrador',
      winnerName,
      loserName,
      score: notice.score,
      reportedAt: notice.reportedAt,
    });
    if (!delivered) {
      throw new Error('Fallo del envío del aviso de partido vencido al administrador');
    }
    return 'sent';
  }

  private async resolveClubAdmin(tenantId: string): Promise<AuthUserDocument | null> {
    if (!Types.ObjectId.isValid(tenantId)) return null;
    const tenant = await TenantModel.findById(tenantId)
      .select('adminUserId')
      .lean<TenantDocument>();
    if (!tenant?.adminUserId) return null;
    return AuthUserModel.findById(tenant.adminUserId)
      .select('email name')
      .lean<AuthUserDocument>();
  }

  private async resolvePlayerName(userId: string): Promise<string> {
    if (!Types.ObjectId.isValid(userId)) return 'Jugador';
    const student = await StudentModel.findOne({ authUserId: new Types.ObjectId(userId) })
      .select('name')
      .lean<StudentDocument>();
    return student?.name?.trim() || 'Jugador';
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
