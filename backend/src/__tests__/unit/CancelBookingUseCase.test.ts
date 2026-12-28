/**
 * Spec 004: CancelBookingUseCase con repositorios mock (propiedad, tenant,
 * recuperación de reembolso pendiente y horario tomado por otro estudiante).
 */
import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import {
  CancelBookingDependencies,
  CancelBookingUseCase,
} from '../../application/use-cases/CancelBookingUseCase';
import {
  BookingForbiddenError,
  BookingNotCancellableError,
  BookingNotFoundError,
} from '../../domain/errors/CancellationErrors';
import { CancellableBooking } from '../../domain/repositories/CancellationRepositories';
import { NotificationPort } from '../../domain/services/NotificationPort';
import { clubNow } from '../../domain/services/ClubTime';

const NOW = new Date('2026-12-15T10:00:00.000Z');
const TENANT_ID = 'tenant-1';
const STUDENT_ID = 'student-1';
const hoursFromNow = (hours: number) => new Date(clubNow(NOW).getTime() + hours * 60 * 60 * 1000);

const buildBooking = (overrides: Partial<CancellableBooking> = {}): CancellableBooking => ({
  id: 'booking-1',
  tenantId: TENANT_ID,
  studentId: STUDENT_ID,
  professorId: 'professor-1',
  scheduleId: 'schedule-1',
  serviceType: 'individual_class',
  status: 'confirmed',
  price: 50000,
  ...overrides,
});

const buildDeps = () => {
  const deps = {
    bookings: {
      findByIdAndTenant: jest.fn<CancelBookingDependencies['bookings']['findByIdAndTenant']>(),
      markCancelled: jest.fn<CancelBookingDependencies['bookings']['markCancelled']>(),
      markRefundDone: jest.fn<CancelBookingDependencies['bookings']['markRefundDone']>(),
    },
    payments: {
      sumPaidByBooking: jest.fn<CancelBookingDependencies['payments']['sumPaidByBooking']>(),
      cancelPendingByBooking: jest.fn<CancelBookingDependencies['payments']['cancelPendingByBooking']>(),
      cancelPaidWalletByBooking: jest.fn<CancelBookingDependencies['payments']['cancelPaidWalletByBooking']>(),
      convertPaidToBalanceCredit: jest.fn<CancelBookingDependencies['payments']['convertPaidToBalanceCredit']>(),
    },
    schedules: {
      findStartTime: jest.fn<CancelBookingDependencies['schedules']['findStartTime']>(),
      releaseIfBookedBy: jest.fn<CancelBookingDependencies['schedules']['releaseIfBookedBy']>(),
    },
    policies: { getWindowHours: jest.fn<CancelBookingDependencies['policies']['getWindowHours']>() },
    balance: {
      syncBalance: jest.fn<CancelBookingDependencies['balance']['syncBalance']>(),
      recordRefund: jest.fn<CancelBookingDependencies['balance']['recordRefund']>(),
    },
    notifications: {
      sendBookingCancelled: jest.fn<NotificationPort['sendBookingCancelled']>(),
    },
  };
  deps.bookings.findByIdAndTenant.mockResolvedValue(buildBooking());
  deps.bookings.markCancelled.mockResolvedValue(true);
  deps.bookings.markRefundDone.mockResolvedValue(undefined);
  deps.payments.sumPaidByBooking.mockResolvedValue(50000);
  deps.payments.cancelPendingByBooking.mockResolvedValue(undefined);
  deps.payments.cancelPaidWalletByBooking.mockResolvedValue(undefined);
  deps.payments.convertPaidToBalanceCredit.mockResolvedValue(undefined);
  deps.schedules.findStartTime.mockResolvedValue(hoursFromNow(48));
  deps.schedules.releaseIfBookedBy.mockResolvedValue(true);
  deps.policies.getWindowHours.mockResolvedValue(24);
  deps.balance.syncBalance.mockResolvedValue(0);
  deps.notifications.sendBookingCancelled.mockResolvedValue(undefined);
  return deps;
};

describe('CancelBookingUseCase', () => {
  let deps: ReturnType<typeof buildDeps>;
  let useCase: CancelBookingUseCase;
  const studentRequest = {
    bookingId: 'booking-1',
    tenantId: TENANT_ID,
    actor: { type: 'student' as const, studentId: STUDENT_ID },
    now: NOW,
  };

  beforeEach(() => {
    deps = buildDeps();
    useCase = new CancelBookingUseCase(deps);
  });

  describe('hora de pared del club', () => {
    it('no da por comenzada una clase que empieza en 2 horas en Colombia', async () => {
      deps.schedules.findStartTime.mockResolvedValue(new Date('2026-12-15T07:00:00.000Z'));

      const preview = await useCase.preview(studentRequest);

      expect(preview).toMatchObject({ allowed: true, withinWindow: false });
    });

    it('cuenta el plazo completo desde la hora del club', async () => {
      deps.schedules.findStartTime.mockResolvedValue(new Date('2026-12-16T05:00:00.000Z'));

      const preview = await useCase.preview(studentRequest);

      expect(preview).toMatchObject({ allowed: true, withinWindow: true, refundAmount: 50000 });
    });

    it('convierte createdAt cuando no hay horario ni fecha de reserva', async () => {
      deps.bookings.findByIdAndTenant.mockResolvedValue(
        buildBooking({ scheduleId: undefined, createdAt: new Date(NOW.getTime() - 60 * 1000) }),
      );

      const preview = await useCase.preview(studentRequest);

      expect(preview.allowed).toBe(false);
    });
  });

  describe('execute', () => {
    it('cancela dentro del plazo, devuelve lo pagado, libera el horario y sincroniza el saldo', async () => {
      const result = await useCase.execute(studentRequest);

      expect(result).toEqual({ bookingId: 'booking-1', status: 'cancelled', refundedAmount: 50000, withinWindow: true });
      expect(deps.bookings.findByIdAndTenant).toHaveBeenCalledWith('booking-1', TENANT_ID);
      expect(deps.bookings.markCancelled).toHaveBeenCalledWith('booking-1', TENANT_ID, {
        cancelledBy: 'student',
        cancelledAt: NOW,
        cancellationReason: undefined,
        refundedAmount: 50000,
        refundStatus: 'pending',
      });
      expect(deps.payments.cancelPendingByBooking).toHaveBeenCalledWith('booking-1');
      expect(deps.payments.cancelPaidWalletByBooking).toHaveBeenCalledWith('booking-1');
      expect(deps.payments.convertPaidToBalanceCredit).toHaveBeenCalledWith('booking-1');
      expect(deps.schedules.releaseIfBookedBy).toHaveBeenCalledWith('schedule-1', STUDENT_ID);
      expect(deps.balance.syncBalance).toHaveBeenCalledWith(STUDENT_ID, TENANT_ID);
      expect(deps.bookings.markRefundDone).toHaveBeenCalledWith('booking-1');
    });

    it('fuera del plazo cancela sin devolver y no toca los pagos realizados', async () => {
      deps.schedules.findStartTime.mockResolvedValue(hoursFromNow(5));

      const result = await useCase.execute(studentRequest);

      expect(result).toEqual({ bookingId: 'booking-1', status: 'cancelled', refundedAmount: 0, withinWindow: false });
      expect(deps.bookings.markCancelled).toHaveBeenCalledWith(
        'booking-1',
        TENANT_ID,
        expect.objectContaining({ refundedAmount: 0, refundStatus: 'none' }),
      );
      expect(deps.payments.cancelPendingByBooking).toHaveBeenCalledWith('booking-1');
      expect(deps.payments.cancelPaidWalletByBooking).not.toHaveBeenCalled();
      expect(deps.payments.convertPaidToBalanceCredit).not.toHaveBeenCalled();
      expect(deps.bookings.markRefundDone).not.toHaveBeenCalled();
      expect(deps.balance.syncBalance).toHaveBeenCalledWith(STUDENT_ID, TENANT_ID);
    });

    it('sin pagos registrados cancela con devolución 0 y refundStatus none', async () => {
      deps.payments.sumPaidByBooking.mockResolvedValue(0);

      const result = await useCase.execute(studentRequest);

      expect(result.refundedAmount).toBe(0);
      expect(deps.bookings.markCancelled).toHaveBeenCalledWith(
        'booking-1',
        TENANT_ID,
        expect.objectContaining({ refundStatus: 'none' }),
      );
    });

    it('el admin devuelve todo aunque falten pocas horas y guarda el motivo', async () => {
      deps.schedules.findStartTime.mockResolvedValue(hoursFromNow(1));

      const result = await useCase.execute({ ...studentRequest, actor: { type: 'admin' }, reason: 'Lluvia' });

      expect(result.refundedAmount).toBe(50000);
      expect(deps.bookings.markCancelled).toHaveBeenCalledWith(
        'booking-1',
        TENANT_ID,
        expect.objectContaining({ cancelledBy: 'admin', cancellationReason: 'Lluvia', refundStatus: 'pending' }),
      );
    });

    it('el profesor dueño devuelve todo', async () => {
      deps.schedules.findStartTime.mockResolvedValue(hoursFromNow(1));

      const result = await useCase.execute({
        ...studentRequest,
        actor: { type: 'professor', professorId: 'professor-1' },
      });

      expect(result.refundedAmount).toBe(50000);
    });

    it('usa bookingDate como inicio en alquiler de cancha', async () => {
      deps.bookings.findByIdAndTenant.mockResolvedValue(
        buildBooking({ serviceType: 'court_rental', scheduleId: undefined, bookingDate: hoursFromNow(30) }),
      );

      const result = await useCase.execute(studentRequest);

      expect(result.withinWindow).toBe(true);
      expect(deps.schedules.findStartTime).not.toHaveBeenCalled();
      expect(deps.schedules.releaseIfBookedBy).not.toHaveBeenCalled();
    });

    it('rechaza con 403 la reserva de otro estudiante sin tocar nada', async () => {
      await expect(
        useCase.execute({ ...studentRequest, actor: { type: 'student', studentId: 'student-2' } }),
      ).rejects.toBeInstanceOf(BookingForbiddenError);
      expect(deps.bookings.markCancelled).not.toHaveBeenCalled();
      expect(deps.payments.convertPaidToBalanceCredit).not.toHaveBeenCalled();
    });

    it('rechaza con 403 a un profesor que no es el de la reserva', async () => {
      await expect(
        useCase.execute({ ...studentRequest, actor: { type: 'professor', professorId: 'professor-2' } }),
      ).rejects.toBeInstanceOf(BookingForbiddenError);
    });

    it('responde 404 cuando la reserva es de otro club', async () => {
      deps.bookings.findByIdAndTenant.mockResolvedValue(null);

      await expect(useCase.execute({ ...studentRequest, tenantId: 'tenant-2' })).rejects.toBeInstanceOf(
        BookingNotFoundError,
      );
      expect(deps.bookings.findByIdAndTenant).toHaveBeenCalledWith('booking-1', 'tenant-2');
    });

    it('responde 409 si la reserva ya estaba cancelada y sin reembolso pendiente', async () => {
      deps.bookings.findByIdAndTenant.mockResolvedValue(buildBooking({ status: 'cancelled', refundStatus: 'done' }));

      await expect(useCase.execute(studentRequest)).rejects.toBeInstanceOf(BookingNotCancellableError);
      expect(deps.bookings.markCancelled).not.toHaveBeenCalled();
      expect(deps.payments.cancelPaidWalletByBooking).not.toHaveBeenCalled();
    });

    it('responde 409 si la reserva está completada', async () => {
      deps.bookings.findByIdAndTenant.mockResolvedValue(buildBooking({ status: 'completed' }));

      await expect(useCase.execute({ ...studentRequest, actor: { type: 'admin' } })).rejects.toBeInstanceOf(
        BookingNotCancellableError,
      );
    });

    it('responde 409 al estudiante si la reserva ya empezó', async () => {
      deps.schedules.findStartTime.mockResolvedValue(hoursFromNow(-1));

      await expect(useCase.execute(studentRequest)).rejects.toBeInstanceOf(BookingNotCancellableError);
      expect(deps.bookings.markCancelled).not.toHaveBeenCalled();
    });

    it('responde 409 cuando otra cancelación gana la transición atómica', async () => {
      deps.bookings.markCancelled.mockResolvedValue(false);
      deps.bookings.findByIdAndTenant
        .mockResolvedValueOnce(buildBooking())
        .mockResolvedValueOnce(buildBooking({ status: 'cancelled', refundStatus: 'done' }));

      await expect(useCase.execute(studentRequest)).rejects.toBeInstanceOf(BookingNotCancellableError);
      expect(deps.payments.convertPaidToBalanceCredit).not.toHaveBeenCalled();
    });

    it('completa el reembolso de una reserva cancelada con refundStatus pending', async () => {
      deps.bookings.findByIdAndTenant.mockResolvedValue(
        buildBooking({ status: 'cancelled', refundStatus: 'pending', refundedAmount: 50000 }),
      );

      const result = await useCase.execute(studentRequest);

      expect(result).toMatchObject({ bookingId: 'booking-1', status: 'cancelled', refundedAmount: 50000 });
      expect(deps.bookings.markCancelled).not.toHaveBeenCalled();
      expect(deps.payments.cancelPaidWalletByBooking).toHaveBeenCalledWith('booking-1');
      expect(deps.payments.convertPaidToBalanceCredit).toHaveBeenCalledWith('booking-1');
      expect(deps.balance.syncBalance).toHaveBeenCalledWith(STUDENT_ID, TENANT_ID);
      expect(deps.bookings.markRefundDone).toHaveBeenCalledWith('booking-1');
    });

    it('recupera el reembolso si perdió la transición pero la ganadora dejó refundStatus pending', async () => {
      deps.bookings.markCancelled.mockResolvedValue(false);
      deps.bookings.findByIdAndTenant
        .mockResolvedValueOnce(buildBooking())
        .mockResolvedValueOnce(buildBooking({ status: 'cancelled', refundStatus: 'pending', refundedAmount: 50000 }));

      const result = await useCase.execute(studentRequest);

      expect(result.refundedAmount).toBe(50000);
      expect(deps.payments.convertPaidToBalanceCredit).toHaveBeenCalledTimes(1);
    });

    it('delega en el repositorio la regla de no liberar un horario tomado por otro estudiante', async () => {
      deps.schedules.releaseIfBookedBy.mockResolvedValue(false);

      const result = await useCase.execute(studentRequest);

      expect(result.status).toBe('cancelled');
      expect(deps.schedules.releaseIfBookedBy).toHaveBeenCalledWith('schedule-1', STUDENT_ID);
      expect(deps.balance.syncBalance).toHaveBeenCalled();
    });
  });

  describe('movimiento de devolución', () => {
    it('registra lo devuelto antes de marcar el reembolso como hecho', async () => {
      await useCase.execute(studentRequest);

      expect(deps.balance.recordRefund).toHaveBeenCalledWith({
        studentId: STUDENT_ID,
        tenantId: TENANT_ID,
        bookingId: 'booking-1',
        amount: 50000,
      });
      expect(deps.balance.recordRefund.mock.invocationCallOrder[0]).toBeLessThan(
        deps.bookings.markRefundDone.mock.invocationCallOrder[0]!,
      );
    });

    it('registra el cargo anulado de una reserva sin pagos', async () => {
      deps.payments.sumPaidByBooking.mockResolvedValue(0);

      await useCase.execute(studentRequest);

      expect(deps.balance.recordRefund).toHaveBeenCalledWith(
        expect.objectContaining({ amount: buildBooking().price }),
      );
    });

    it('no registra nada si lo pagado no se devuelve', async () => {
      deps.schedules.findStartTime.mockResolvedValue(hoursFromNow(5));

      await useCase.execute(studentRequest);

      expect(deps.balance.recordRefund).not.toHaveBeenCalled();
    });
  });

  describe('avisos de cancelación (spec 006)', () => {
    it('envía el aviso con el inicio de la clase, la cancha y la devolución', async () => {
      await useCase.execute(studentRequest);

      expect(deps.notifications.sendBookingCancelled).toHaveBeenCalledTimes(1);
      expect(deps.notifications.sendBookingCancelled).toHaveBeenCalledWith(
        expect.objectContaining({
          bookingId: 'booking-1',
          tenantId: TENANT_ID,
          studentId: STUDENT_ID,
          professorId: 'professor-1',
          cancelledBy: 'student',
          refundedAmount: 50000,
          startsAt: hoursFromNow(48),
        }),
      );
    });

    it('no duplica el aviso al completar el reembolso de una cancelación anterior', async () => {
      deps.bookings.findByIdAndTenant.mockResolvedValue(
        buildBooking({ status: 'cancelled', refundStatus: 'pending', refundedAmount: 50000 }),
      );

      await useCase.execute(studentRequest);

      expect(deps.notifications.sendBookingCancelled).not.toHaveBeenCalled();
    });

    it('no duplica el aviso cuando otra cancelación ganó la transición', async () => {
      deps.bookings.markCancelled.mockResolvedValue(false);
      deps.bookings.findByIdAndTenant
        .mockResolvedValueOnce(buildBooking())
        .mockResolvedValueOnce(buildBooking({ status: 'cancelled', refundStatus: 'done' }));

      await expect(useCase.execute(studentRequest)).rejects.toBeInstanceOf(
        BookingNotCancellableError,
      );
      expect(deps.notifications.sendBookingCancelled).not.toHaveBeenCalled();
    });

    it('no interrumpe la cancelación si el envío del aviso falla', async () => {
      deps.notifications.sendBookingCancelled.mockRejectedValue(new Error('SMTP caído'));

      const result = await useCase.execute(studentRequest);
      await new Promise((resolve) => setImmediate(resolve));

      expect(result.status).toBe('cancelled');
      expect(deps.bookings.markCancelled).toHaveBeenCalledTimes(1);
      expect(deps.balance.syncBalance).toHaveBeenCalledWith(STUDENT_ID, TENANT_ID);
    });

    it('envía el aviso aunque la liquidación del dinero falle', async () => {
      deps.balance.syncBalance.mockRejectedValue(new Error('sync caída'));

      await expect(useCase.execute(studentRequest)).rejects.toThrow('sync caída');
      await new Promise((resolve) => setImmediate(resolve));

      expect(deps.notifications.sendBookingCancelled).toHaveBeenCalledTimes(1);
    });

    it('opera sin puerto de notificaciones configurado', async () => {
      useCase = new CancelBookingUseCase({ ...deps, notifications: undefined });

      const result = await useCase.execute(studentRequest);

      expect(result.status).toBe('cancelled');
    });
  });

  describe('preview', () => {
    it('devuelve el monto a devolver y el plazo del club sin modificar nada', async () => {
      deps.policies.getWindowHours.mockResolvedValue(36);
      deps.schedules.findStartTime.mockResolvedValue(hoursFromNow(40));

      const preview = await useCase.preview(studentRequest);

      expect(preview).toEqual({
        allowed: true,
        withinWindow: true,
        windowHours: 36,
        paidAmount: 50000,
        refundAmount: 50000,
      });
      expect(deps.bookings.markCancelled).not.toHaveBeenCalled();
    });

    it('indica que no hay devolución fuera del plazo', async () => {
      deps.schedules.findStartTime.mockResolvedValue(hoursFromNow(3));

      const preview = await useCase.preview(studentRequest);

      expect(preview).toMatchObject({ allowed: true, withinWindow: false, paidAmount: 50000, refundAmount: 0 });
    });

    it('informa el motivo cuando no se puede cancelar', async () => {
      deps.bookings.findByIdAndTenant.mockResolvedValue(buildBooking({ status: 'completed' }));

      const preview = await useCase.preview(studentRequest);

      expect(preview.allowed).toBe(false);
      expect(preview.reason).toBeDefined();
    });

    it('aplica la misma verificación de propiedad y de club', async () => {
      await expect(
        useCase.preview({ ...studentRequest, actor: { type: 'student', studentId: 'student-2' } }),
      ).rejects.toBeInstanceOf(BookingForbiddenError);

      deps.bookings.findByIdAndTenant.mockResolvedValue(null);
      await expect(useCase.preview(studentRequest)).rejects.toBeInstanceOf(BookingNotFoundError);
    });
  });
});
