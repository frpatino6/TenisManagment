/**
 * Spec 006: plantillas de aviso de cancelación y recordatorio en EmailService
 * (escape HTML contra inyección, datos renderizados y tolerancia a fallo SMTP).
 */
import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { EmailService } from '../../infrastructure/services/EmailService';
import { config } from '../../infrastructure/config';

const mockSendMail = jest.fn();

jest.mock('nodemailer', () => ({
  __esModule: true,
  default: {
    createTransport: jest.fn(() => ({ sendMail: mockSendMail })),
  },
}));

const STARTS_AT = new Date('2026-12-16T10:00:00.000Z');

describe('EmailService plantillas de reservas', () => {
  let emailService: EmailService;

  beforeEach(() => {
    mockSendMail.mockReset();
    mockSendMail.mockResolvedValue({ messageId: 'msg-1' });
    emailService = new EmailService();
  });

  describe('sendBookingCancelledEmail', () => {
    it('envía al destinatario con el remitente configurado', async () => {
      const delivered = await emailService.sendBookingCancelledEmail({
        to: 'ana@test.com',
        studentName: 'Ana',
        courtName: 'Cancha Central',
        startsAt: STARTS_AT,
        refundedAmount: 50000,
      });

      expect(delivered).toBe(true);
      expect(mockSendMail).toHaveBeenCalledTimes(1);
      expect(mockSendMail).toHaveBeenCalledWith(
        expect.objectContaining({ to: 'ana@test.com', from: config.email.from }),
      );
    });

    it('renderiza la fecha de pared del club y el monto devuelto', async () => {
      await emailService.sendBookingCancelledEmail({
        to: 'ana@test.com',
        studentName: 'Ana',
        courtName: 'Cancha Central',
        startsAt: STARTS_AT,
        refundedAmount: 50000,
      });

      const html = mockSendMail.mock.calls[0]![0].html as string;
      expect(html).toContain('diciembre');
      expect(html).toContain('10:00');
      expect(html).toContain('50.000');
    });

    it('omite la línea de devolución cuando el monto es 0', async () => {
      await emailService.sendBookingCancelledEmail({
        to: 'ana@test.com',
        studentName: 'Ana',
        courtName: 'Cancha Central',
        startsAt: STARTS_AT,
        refundedAmount: 0,
      });

      const html = mockSendMail.mock.calls[0]![0].html as string;
      expect(html).not.toContain('Monto devuelto');
    });

    it('escapa los datos dinámicos para evitar inyección de HTML', async () => {
      await emailService.sendBookingCancelledEmail({
        to: 'ana@test.com',
        studentName: 'Ana <img src=x onerror=alert(1)>',
        courtName: 'Cancha & "Central"',
        startsAt: STARTS_AT,
        refundedAmount: 50000,
        cancellationReason: '<script>alert("xss")</script>',
      });

      const html = mockSendMail.mock.calls[0]![0].html as string;
      expect(html).not.toContain('<img src=x');
      expect(html).not.toContain('<script>');
      expect(html).toContain('&lt;img src=x onerror=alert(1)&gt;');
      expect(html).toContain('&lt;script&gt;');
      expect(html).toContain('Cancha &amp; &quot;Central&quot;');
    });

    it('muestra la fecha por confirmar cuando no hay fecha', async () => {
      await emailService.sendBookingCancelledEmail({
        to: 'ana@test.com',
        studentName: 'Ana',
        courtName: 'Cancha Central',
        refundedAmount: 0,
      });

      const html = mockSendMail.mock.calls[0]![0].html as string;
      expect(html).toContain('por confirmar');
    });

    it('devuelve false cuando el envío falla', async () => {
      mockSendMail.mockRejectedValueOnce(new Error('SMTP caído'));

      const delivered = await emailService.sendBookingCancelledEmail({
        to: 'ana@test.com',
        studentName: 'Ana',
        courtName: 'Cancha Central',
        startsAt: STARTS_AT,
        refundedAmount: 0,
      });

      expect(delivered).toBe(false);
    });
  });

  describe('sendBookingCancelledProfessorEmail', () => {
    it('envía el aviso al profesor con el nombre del estudiante escapado', async () => {
      const delivered = await emailService.sendBookingCancelledProfessorEmail({
        to: 'profe@test.com',
        professorName: 'Profe Leo',
        studentName: 'Ana <b>gravosa</b>',
        courtName: 'Cancha Central',
        startsAt: STARTS_AT,
      });

      const html = mockSendMail.mock.calls[0]![0].html as string;
      expect(delivered).toBe(true);
      expect(html).toContain('Ana &lt;b&gt;gravosa&lt;/b&gt;');
      expect(html).not.toContain('<b>');
      expect(mockSendMail).toHaveBeenCalledWith(
        expect.objectContaining({ to: 'profe@test.com' }),
      );
    });
  });

  describe('sendBookingReminderEmail', () => {
    it('envía el recordatorio con fecha, cancha y valor', async () => {
      const delivered = await emailService.sendBookingReminderEmail({
        to: 'ana@test.com',
        studentName: 'Ana',
        courtName: 'Cancha Central',
        startsAt: STARTS_AT,
        price: 80000,
      });

      const html = mockSendMail.mock.calls[0]![0].html as string;
      expect(delivered).toBe(true);
      expect(html).toContain('diciembre');
      expect(html).toContain('80.000');
      expect(mockSendMail).toHaveBeenCalledWith(
        expect.objectContaining({ to: 'ana@test.com' }),
      );
    });

    it('escapa el nombre del estudiante', async () => {
      await emailService.sendBookingReminderEmail({
        to: 'ana@test.com',
        studentName: "<script>alert('xss')</script>",
        courtName: 'Cancha Central',
        startsAt: STARTS_AT,
        price: 80000,
      });

      const html = mockSendMail.mock.calls[0]![0].html as string;
      expect(html).not.toContain('<script>');
      expect(html).toContain('&lt;script&gt;');
    });

    it('devuelve false cuando el envío falla', async () => {
      mockSendMail.mockRejectedValueOnce(new Error('SMTP caído'));

      const delivered = await emailService.sendBookingReminderEmail({
        to: 'ana@test.com',
        studentName: 'Ana',
        courtName: 'Cancha Central',
        startsAt: STARTS_AT,
        price: 80000,
      });

      expect(delivered).toBe(false);
    });
  });

  describe('sendMatchPendingExpiredAdminEmail', () => {
    it('avisa al administrador con asunto de partidos por validar y datos escapados', async () => {
      const delivered = await emailService.sendMatchPendingExpiredAdminEmail({
        to: 'admin@test.com',
        adminName: 'Admin <Club>',
        winnerName: 'Ana & Luis',
        loserName: 'Rival',
        score: '6-2, 6-4',
        reportedAt: STARTS_AT,
      });

      expect(delivered).toBe(true);
      expect(mockSendMail).toHaveBeenCalledWith(
        expect.objectContaining({
          to: 'admin@test.com',
          subject: 'Partidos por validar - CourtHub',
        }),
      );
      const html = mockSendMail.mock.calls[0]![0].html as string;
      expect(html).toContain('48 horas');
      expect(html).toContain('panel de administración');
      expect(html).toContain('Admin &lt;Club&gt;');
      expect(html).toContain('Ana &amp; Luis');
      expect(html).not.toContain('<Club>');
    });

    it('devuelve false cuando el envío falla', async () => {
      mockSendMail.mockRejectedValueOnce(new Error('SMTP caído'));

      const delivered = await emailService.sendMatchPendingExpiredAdminEmail({
        to: 'admin@test.com',
        adminName: 'Admin',
        winnerName: 'Ana',
        loserName: 'Luis',
        score: '6-2, 6-4',
        reportedAt: STARTS_AT,
      });

      expect(delivered).toBe(false);
    });
  });
});
