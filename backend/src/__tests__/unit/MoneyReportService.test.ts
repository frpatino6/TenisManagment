/**
 * Spec 005 (tareas 4 y 4b): definición única de cobrado, por cobrar y saldo a favor.
 */
import { describe, it, beforeAll, beforeEach, afterAll, expect, jest } from '@jest/globals';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import { MoneyReportService } from '../../application/services/MoneyReportService';
import { TenantAdminController } from '../../application/controllers/TenantAdminController';
import { ProfessorDashboardController } from '../../application/controllers/ProfessorDashboardController';
import { TenantService } from '../../application/services/TenantService';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { MongoCancellationPaymentRepository } from '../../infrastructure/repositories/MongoCancellationRepositories';

describe('MoneyReportService', () => {
  let mongo: MongoMemoryServer;
  const service = new MoneyReportService();
  const tenantId = new Types.ObjectId();
  const studentId = new Types.ObjectId();
  const authUserId = new Types.ObjectId();
  let professorId: Types.ObjectId;

  const pay = (amount: number, overrides: Record<string, unknown> = {}) =>
    PaymentModel.create({
      tenantId,
      studentId,
      professorId,
      amount,
      date: new Date(),
      status: 'paid',
      method: 'cash',
      ...overrides,
    });

  const completedBooking = (price: number) =>
    BookingModel.collection.insertOne({
      tenantId,
      studentId,
      professorId,
      price,
      status: 'completed',
      bookingDate: new Date(),
    });

  const respond = () => ({ status: jest.fn().mockReturnThis(), json: jest.fn() });

  const adminMetrics = async () => {
    const res = respond();
    const controller = new TenantAdminController(new TenantService());
    await controller.getMetrics({ tenantId: tenantId.toString() } as never, res as never);
    return (res.json.mock.calls[0][0] as { payments: Record<string, number> }).payments;
  };

  const professorEarnings = async () => {
    const res = respond();
    const controller = new ProfessorDashboardController();
    await controller.getEarningsStats(
      { user: { id: authUserId.toString() }, tenantId: tenantId.toString() } as never,
      res as never
    );
    return res.json.mock.calls[0][0] as Record<string, number>;
  };

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
  });

  beforeEach(async () => {
    await Promise.all([
      PaymentModel.deleteMany({}),
      BookingModel.deleteMany({}),
      ProfessorModel.deleteMany({}),
    ]);
    professorId = new Types.ObjectId();
    await ProfessorModel.collection.insertOne({ _id: professorId, authUserId });
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  describe('getCollected', () => {
    it('excludes pending, cancelled, wallet and other tenants', async () => {
      await pay(100);
      await pay(20, { status: 'pending' });
      await pay(30, { status: 'cancelled' });
      await pay(40, { method: 'wallet' });
      await pay(50, { tenantId: new Types.ObjectId() });

      expect(await service.getCollected({ tenantId })).toEqual({ total: 100, count: 1 });
    });

    it('filters by payment date range', async () => {
      await pay(100);
      await pay(70, { date: new Date('2020-01-15') });

      const result = await service.getCollected({
        tenantId,
        range: { start: new Date('2020-01-01'), end: new Date('2020-01-31') },
      });

      expect(result.total).toBe(70);
    });
  });

  describe('getReceivable', () => {
    it('adds pending payments and unpaid completed bookings without counting twice', async () => {
      const withPending = await completedBooking(25);
      await completedBooking(60);
      const paid = await completedBooking(80);
      await pay(25, { status: 'pending', bookingId: withPending.insertedId });
      await pay(80, { bookingId: paid.insertedId });

      expect(await service.getReceivable({ tenantId })).toEqual({ pending: 25, accrued: 60, total: 85 });
    });
  });

  describe('getStudentSpent', () => {
    it('excludes wallet, pending and cancelled', async () => {
      await pay(40, { method: 'wallet' });
      await pay(10);
      await pay(20, { status: 'pending' });
      await pay(30, { status: 'cancelled' });

      expect(await service.getStudentSpent({ tenantId, studentId })).toBe(10);
    });
  });

  describe('getProfessorEarnings', () => {
    it('includes wallet and excludes pending, cancelled and other professors', async () => {
      await pay(100);
      await pay(40, { method: 'wallet' });
      await pay(20, { status: 'pending' });
      await pay(30, { status: 'cancelled' });
      await pay(50, { professorId: new Types.ObjectId() });

      expect(await service.getProfessorEarnings({ tenantId, professorId })).toEqual({ total: 140, count: 2 });
    });
  });

  describe('admin and professor views', () => {
    it('exclude wallet for the admin, include it for the professor and keep receivable apart', async () => {
      await pay(100);
      await pay(20, { status: 'pending' });
      await pay(30, { status: 'cancelled' });
      await pay(40, { method: 'wallet' });

      const admin = await adminMetrics();
      const professor = await professorEarnings();

      expect(admin.revenue).toBe(100);
      expect(professor).toEqual({
        monthlyEarnings: 140,
        weeklyEarnings: 140,
        classesThisMonth: 2,
        totalEarnings: 140,
        pendingMonthlyEarnings: 20,
        pendingWeeklyEarnings: 20,
        pendingTotalEarnings: 20,
      });
    });

    it('keeps admin collected, raises student credit and lowers professor collected on refund to balance', async () => {
      const bookingId = new Types.ObjectId();
      await BookingModel.collection.insertOne({
        _id: bookingId,
        tenantId,
        studentId,
        professorId,
        price: 100,
        status: 'confirmed',
        bookingDate: new Date(),
      });
      await pay(100, { bookingId });
      const creditBefore = await service.studentCredit(tenantId);

      await BookingModel.updateOne({ _id: bookingId }, { $set: { status: 'cancelled' } });
      await new MongoCancellationPaymentRepository().convertPaidToBalanceCredit(bookingId.toString());

      expect(creditBefore).toBe(0);
      expect(await service.studentCredit(tenantId)).toBe(100);
      expect((await adminMetrics()).revenue).toBe(100);
      expect((await professorEarnings()).totalEarnings).toBe(0);
    });
  });
});
