/**
 * Spec 004: cancelación contra MongoDB en memoria (idempotencia y consistencia
 * del saldo entre calculateBalance, getBulkBalances y StudentTenant.balance).
 */
import { describe, it, beforeAll, beforeEach, afterAll, expect } from '@jest/globals';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import { BalanceService } from '../../../application/services/BalanceService';
import { CancelBookingUseCase } from '../../../application/use-cases/CancelBookingUseCase';
import { createCancelBookingUseCase } from '../../../infrastructure/di/cancelBookingFactory';
import { BookingModel } from '../../../infrastructure/database/models/BookingModel';
import { PaymentModel } from '../../../infrastructure/database/models/PaymentModel';
import { ScheduleModel } from '../../../infrastructure/database/models/ScheduleModel';
import { StudentTenantModel } from '../../../infrastructure/database/models/StudentTenantModel';
import { TenantModel } from '../../../infrastructure/database/models/TenantModel';
import { BookingNotCancellableError } from '../../../domain/errors/CancellationErrors';

const NOW = new Date('2026-12-15T10:00:00.000Z');
const hoursFromNow = (hours: number) => new Date(NOW.getTime() + hours * 60 * 60 * 1000);
const PRICE = 50000;
const TOP_UP = 100000;

type PaymentKind = 'wallet' | 'cash' | 'card' | 'transfer' | 'none';

describe('CancelBookingUseCase con MongoDB', () => {
  let mongo: MongoMemoryServer;
  let useCase: CancelBookingUseCase;
  const balanceService = new BalanceService();
  let tenantId: Types.ObjectId;
  let studentId: Types.ObjectId;
  let professorId: Types.ObjectId;

  const studentActor = () => ({ type: 'student' as const, studentId: studentId.toString() });

  const createScenario = async (kind: PaymentKind, hoursUntilStart: number) => {
    const schedule = await ScheduleModel.create({
      tenantId,
      professorId,
      studentId,
      date: hoursFromNow(hoursUntilStart),
      startTime: hoursFromNow(hoursUntilStart),
      endTime: hoursFromNow(hoursUntilStart + 1),
      isAvailable: false,
      status: 'confirmed',
    });
    const booking = await BookingModel.create({
      tenantId,
      studentId,
      professorId,
      scheduleId: schedule._id,
      serviceType: 'individual_class',
      price: PRICE,
      status: kind === 'none' ? 'pending' : 'confirmed',
    });
    if (kind !== 'none') {
      await PaymentModel.create({
        tenantId,
        studentId,
        professorId,
        bookingId: booking._id,
        amount: PRICE,
        date: NOW,
        status: 'paid',
        method: kind,
      });
    }
    return { schedule, booking };
  };

  const expectConsistentBalance = async (expected: number) => {
    const calculated = await balanceService.calculateBalance(studentId, tenantId);
    const bulk = (await balanceService.getBulkBalances(tenantId)).get(studentId.toString());
    const cached = (await StudentTenantModel.findOne({ studentId, tenantId }))?.balance;
    expect(calculated).toBe(expected);
    expect(bulk).toBe(expected);
    expect(cached).toBe(expected);
  };

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
    useCase = createCancelBookingUseCase();
  });

  beforeEach(async () => {
    await Promise.all([
      BookingModel.deleteMany({}),
      PaymentModel.deleteMany({}),
      ScheduleModel.deleteMany({}),
      StudentTenantModel.deleteMany({}),
      TenantModel.deleteMany({}),
    ]);
    tenantId = new Types.ObjectId();
    studentId = new Types.ObjectId();
    professorId = new Types.ObjectId();
    await PaymentModel.create({
      tenantId,
      studentId,
      amount: TOP_UP,
      date: NOW,
      status: 'paid',
      method: 'cash',
    });
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  describe('saldo final', () => {
    const cases: Array<{ kind: PaymentKind; inside: number; outside: number }> = [
      { kind: 'wallet', inside: TOP_UP, outside: TOP_UP - PRICE },
      { kind: 'cash', inside: TOP_UP + PRICE, outside: TOP_UP },
      { kind: 'card', inside: TOP_UP + PRICE, outside: TOP_UP },
      { kind: 'transfer', inside: TOP_UP + PRICE, outside: TOP_UP },
      { kind: 'none', inside: TOP_UP, outside: TOP_UP },
    ];

    it.each(cases)('pago $kind dentro del plazo', async ({ kind, inside }) => {
      const { booking, schedule } = await createScenario(kind, 48);

      const result = await useCase.execute({
        bookingId: booking.id,
        tenantId: tenantId.toString(),
        actor: studentActor(),
        now: NOW,
      });

      expect(result).toMatchObject({ status: 'cancelled', withinWindow: true, refundedAmount: kind === 'none' ? 0 : PRICE });
      await expectConsistentBalance(inside);

      const saved = await BookingModel.findById(booking._id);
      expect(saved).toMatchObject({
        status: 'cancelled',
        cancelledBy: 'student',
        refundedAmount: kind === 'none' ? 0 : PRICE,
        refundStatus: kind === 'none' ? 'none' : 'done',
      });
      const freed = await ScheduleModel.findById(schedule._id);
      expect(freed?.isAvailable).toBe(true);
      expect(freed?.studentId).toBeUndefined();
      expect(freed?.status).toBe('cancelled');
    });

    it.each(cases)('pago $kind fuera del plazo', async ({ kind, outside }) => {
      const { booking } = await createScenario(kind, 5);

      const result = await useCase.execute({
        bookingId: booking.id,
        tenantId: tenantId.toString(),
        actor: studentActor(),
        now: NOW,
      });

      expect(result).toMatchObject({ status: 'cancelled', withinWindow: false, refundedAmount: 0 });
      await expectConsistentBalance(outside);
      expect(await BookingModel.findById(booking._id)).toMatchObject({ status: 'cancelled', refundStatus: 'none' });
    });

    it('el admin devuelve el pago en efectivo aunque falten pocas horas', async () => {
      const { booking } = await createScenario('cash', 1);

      await useCase.execute({ bookingId: booking.id, tenantId: tenantId.toString(), actor: { type: 'admin' }, now: NOW });

      await expectConsistentBalance(TOP_UP + PRICE);
    });

    it('convierte el pago en efectivo en recarga sin crear otro Payment', async () => {
      const { booking } = await createScenario('cash', 48);
      const before = await PaymentModel.countDocuments({});

      await useCase.execute({ bookingId: booking.id, tenantId: tenantId.toString(), actor: studentActor(), now: NOW });

      expect(await PaymentModel.countDocuments({})).toBe(before);
      const converted = await PaymentModel.findOne({ refundedBookingId: booking._id }).lean();
      expect(converted?.status).toBe('paid');
      expect(converted?.bookingId).toBeUndefined();
      expect(converted?.professorId).toBeUndefined();
    });

    it('cancela los pagos pendientes de la reserva incluso sin devolución', async () => {
      const { booking } = await createScenario('none', 5);
      const pending = await PaymentModel.create({
        tenantId,
        studentId,
        bookingId: booking._id,
        amount: PRICE,
        date: NOW,
        status: 'pending',
        method: 'transfer',
      });

      await useCase.execute({ bookingId: booking.id, tenantId: tenantId.toString(), actor: studentActor(), now: NOW });

      expect((await PaymentModel.findById(pending._id))?.status).toBe('cancelled');
      await expectConsistentBalance(TOP_UP);
    });

    it('respeta el plazo configurado por el club', async () => {
      await TenantModel.create({
        _id: tenantId,
        name: 'Club',
        slug: 'club-plazo',
        adminUserId: new Types.ObjectId(),
        config: { cancellationPolicy: { windowHours: 72 } },
      });
      const { booking } = await createScenario('cash', 48);

      const result = await useCase.execute({
        bookingId: booking.id,
        tenantId: tenantId.toString(),
        actor: studentActor(),
        now: NOW,
      });

      expect(result).toMatchObject({ withinWindow: false, refundedAmount: 0 });
    });
  });

  describe('idempotencia', () => {
    it.each(['wallet', 'cash'] as const)('dos cancelaciones simultáneas con pago %s devuelven una sola vez', async (kind) => {
      const { booking } = await createScenario(kind, 48);
      const request = { bookingId: booking.id, tenantId: tenantId.toString(), actor: studentActor(), now: NOW };

      const outcomes = await Promise.allSettled([useCase.execute(request), useCase.execute(request)]);

      expect(outcomes.some((outcome) => outcome.status === 'fulfilled')).toBe(true);
      outcomes
        .filter((outcome): outcome is PromiseRejectedResult => outcome.status === 'rejected')
        .forEach((outcome) => expect(outcome.reason).toBeInstanceOf(BookingNotCancellableError));
      await expectConsistentBalance(kind === 'wallet' ? TOP_UP : TOP_UP + PRICE);
      expect(await PaymentModel.countDocuments({ refundedBookingId: booking._id })).toBe(kind === 'cash' ? 1 : 0);
    });

    it('una segunda cancelación posterior responde 409 sin mover dinero', async () => {
      const { booking } = await createScenario('cash', 48);
      const request = { bookingId: booking.id, tenantId: tenantId.toString(), actor: studentActor(), now: NOW };

      await useCase.execute(request);
      await expect(useCase.execute(request)).rejects.toBeInstanceOf(BookingNotCancellableError);

      await expectConsistentBalance(TOP_UP + PRICE);
    });

    it('completa una cancelación interrumpida con refundStatus pending', async () => {
      const { booking } = await createScenario('cash', 48);
      await BookingModel.updateOne(
        { _id: booking._id },
        { $set: { status: 'cancelled', refundedAmount: PRICE, refundStatus: 'pending', cancelledBy: 'student' } },
      );

      const result = await useCase.execute({
        bookingId: booking.id,
        tenantId: tenantId.toString(),
        actor: studentActor(),
        now: NOW,
      });

      expect(result.refundedAmount).toBe(PRICE);
      await expectConsistentBalance(TOP_UP + PRICE);
      expect((await BookingModel.findById(booking._id))?.refundStatus).toBe('done');
    });

    it('no libera el horario si otro estudiante ya lo tomó', async () => {
      const { booking, schedule } = await createScenario('cash', 48);
      const otherStudent = new Types.ObjectId();
      await ScheduleModel.updateOne({ _id: schedule._id }, { $set: { studentId: otherStudent } });

      await useCase.execute({ bookingId: booking.id, tenantId: tenantId.toString(), actor: studentActor(), now: NOW });

      const untouched = await ScheduleModel.findById(schedule._id);
      expect(untouched?.studentId?.toString()).toBe(otherStudent.toString());
      expect(untouched?.isAvailable).toBe(false);
    });
  });
});
