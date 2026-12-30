import { afterAll, beforeAll, beforeEach, describe, expect, it, jest } from '@jest/globals';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import { GetDaySummaryUseCase } from '../../application/use-cases/GetDaySummaryUseCase';
import { MoneyReportService } from '../../application/services/MoneyReportService';
import { TenantAdminController } from '../../application/controllers/TenantAdminController';
import { TenantService } from '../../application/services/TenantService';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { clubNow } from '../../domain/services/ClubTime';

describe('GetDaySummaryUseCase', () => {
  const tenantId = new Types.ObjectId().toString();
  const fixedNow = new Date('2026-12-29T15:00:00.000Z');
  const clubDay = '2026-12-29';
  const dayStart = new Date('2026-12-29T00:00:00.000Z');
  const dayEnd = new Date('2026-12-29T23:59:59.999Z');

  const createMoneyReportMock = () => ({
    getCollected: jest.fn(),
    getReceivable: jest.fn(),
    studentCredit: jest.fn(),
  });

  describe('with mocked BookingModel and MoneyReportService', () => {
    let moneyReport: ReturnType<typeof createMoneyReportMock>;
    let useCase: GetDaySummaryUseCase;

    beforeEach(() => {
      moneyReport = createMoneyReportMock();
      useCase = new GetDaySummaryUseCase(
        moneyReport as unknown as MoneyReportService
      );
    });

    it('returns bookings, money and student credit for the current club day', async () => {
      const countDocuments = jest
        .spyOn(BookingModel, 'countDocuments')
        .mockImplementation(async (filter: Record<string, unknown>) => {
          const status = filter.status;
          if (status === 'confirmed') return 2;
          if (status === 'pending') return 1;
          return 3;
        });
      moneyReport.getCollected.mockResolvedValue({ total: 100000, count: 2 });
      moneyReport.getReceivable.mockResolvedValue({ pending: 50000, accrued: 0, total: 50000 });
      moneyReport.studentCredit.mockResolvedValue(20000);

      const summary = await useCase.execute(tenantId, fixedNow);

      expect(summary).toEqual({
        date: clubDay,
        bookings: { total: 3, confirmed: 2, pending: 1 },
        collected: 100000,
        receivable: 50000,
        studentCredit: 20000,
      });
      expect(countDocuments).toHaveBeenCalledWith(
        expect.objectContaining({
          tenantId: new Types.ObjectId(tenantId),
          bookingDate: { $gte: dayStart, $lte: dayEnd },
          status: { $ne: 'cancelled' },
        })
      );
      expect(moneyReport.getCollected).toHaveBeenCalledWith({
        tenantId,
        range: { start: dayStart, end: dayEnd },
      });
      expect(moneyReport.getReceivable).toHaveBeenCalledWith({
        tenantId,
        range: { start: dayStart, end: dayEnd },
      });
      expect(moneyReport.studentCredit).toHaveBeenCalledWith(tenantId);
    });

    it('returns zeros when there is no data for the day', async () => {
      jest.spyOn(BookingModel, 'countDocuments').mockResolvedValue(0);
      moneyReport.getCollected.mockResolvedValue({ total: 0, count: 0 });
      moneyReport.getReceivable.mockResolvedValue({ pending: 0, accrued: 0, total: 0 });
      moneyReport.studentCredit.mockResolvedValue(0);

      const summary = await useCase.execute(tenantId, fixedNow);

      expect(summary).toEqual({
        date: clubDay,
        bookings: { total: 0, confirmed: 0, pending: 0 },
        collected: 0,
        receivable: 0,
        studentCredit: 0,
      });
    });
  });

  describe('with the real MoneyReportService', () => {
    let mongo: MongoMemoryServer;
    const service = new MoneyReportService();
    const useCase = new GetDaySummaryUseCase(service);

    beforeAll(async () => {
      mongo = await MongoMemoryServer.create();
      await mongoose.connect(mongo.getUri());
    });

    beforeEach(async () => {
      await Promise.all([PaymentModel.deleteMany({}), BookingModel.deleteMany({})]);
    });

    afterAll(async () => {
      await mongoose.disconnect();
      await mongo.stop();
    });

    it('does not count cancelled bookings in the total', async () => {
      const tenant = new Types.ObjectId(tenantId);
      await BookingModel.collection.insertMany(
        ['confirmed', 'pending', 'completed', 'cancelled'].map((status) => ({
          tenantId: tenant,
          bookingDate: new Date('2026-12-29T12:00:00.000Z'),
          status,
        }))
      );

      const summary = await useCase.execute(tenantId, fixedNow);

      expect(summary.bookings).toEqual({ total: 3, confirmed: 1, pending: 1 });
    });

    it('excludes wallet payments from collected and matches /metrics for the same day', async () => {
      const now = clubNow();
      const today = new Date(
        Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate(), 12, 0, 0)
      );
      const tenant = new Types.ObjectId(tenantId);
      const studentId = new Types.ObjectId();
      await PaymentModel.create([
        {
          tenantId: tenant,
          studentId,
          amount: 60000,
          date: today,
          status: 'paid',
          method: 'cash',
        },
        {
          tenantId: tenant,
          studentId,
          amount: 40000,
          date: today,
          status: 'paid',
          method: 'transfer',
        },
        {
          tenantId: tenant,
          studentId,
          amount: 90000,
          date: today,
          status: 'paid',
          method: 'wallet',
        },
        {
          tenantId: tenant,
          studentId,
          amount: 50000,
          date: today,
          status: 'pending',
          method: 'transfer',
        },
      ]);

      const summary = await useCase.execute(tenantId);

      expect(summary.collected).toBe(100000);
      expect(summary.receivable).toBe(50000);

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };
      const controller = new TenantAdminController(new TenantService());
      await controller.getMetrics({ tenantId } as never, res as never);
      const metrics = res.json.mock.calls[0][0] as {
        payments: { revenue: number; receivable: number; studentCredit: number };
      };

      expect(summary.collected).toBe(metrics.payments.revenue);
      expect(summary.receivable).toBe(metrics.payments.receivable);
      expect(summary.studentCredit).toBe(metrics.payments.studentCredit);
    });
  });
});
