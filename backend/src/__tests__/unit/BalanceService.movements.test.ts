import { afterAll, beforeAll, beforeEach, describe, expect, it } from '@jest/globals';
import mongoose, { Types } from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { BalanceService } from '../../application/services/BalanceService';
import { BalanceMovementModel } from '../../infrastructure/database/models/BalanceMovementModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';

describe('BalanceService movements', () => {
  let mongo: MongoMemoryServer;
  const service = new BalanceService();
  const studentId = new Types.ObjectId();
  const tenantId = new Types.ObjectId();

  const topUp = (amount: number) =>
    PaymentModel.create({ tenantId, studentId, amount, date: new Date(), status: 'paid', method: 'card' });

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
    await BalanceMovementModel.init();
  });

  beforeEach(async () => {
    await Promise.all([
      BalanceMovementModel.deleteMany({}),
      BookingModel.deleteMany({}),
      PaymentModel.deleteMany({}),
      StudentTenantModel.deleteMany({}),
    ]);
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  it('keeps an adjustment after a later booking', async () => {
    await service.recordAdjustment({ studentId, tenantId, type: 'add', amount: 100, reason: 'Cortesía' });
    await BookingModel.collection.insertOne({ studentId, tenantId, status: 'confirmed', price: 30 });

    expect(await service.syncBalance(studentId, tenantId)).toBe(70);
    expect((await service.getBulkBalances(tenantId)).get(studentId.toString())).toBe(70);
  });

  it('ignores the opening movement', async () => {
    await BalanceMovementModel.create({
      tenantId, studentId, type: 'opening', amount: 500, balanceBefore: 500, balanceAfter: 500, reason: 'Apertura',
    });

    expect(await service.calculateBalance(studentId, tenantId)).toBe(0);
  });

  it('stores the real delta for set and subtract', async () => {
    await topUp(50);
    const set = await service.recordAdjustment({ studentId, tenantId, type: 'set', amount: 20, reason: 'Fijar' });
    const subtract = await service.recordAdjustment({ studentId, tenantId, type: 'subtract', amount: 25, reason: 'Resta' });

    expect(set.movement).toMatchObject({ amount: -30, balanceBefore: 50, balanceAfter: 20 });
    expect(subtract.movement).toMatchObject({ amount: -25, balanceBefore: 20, balanceAfter: -5 });
    expect(subtract.newBalance).toBe(-5);
  });

  it('records top-up and booking charge', async () => {
    await service.recordOnlinePayment(await topUp(80));
    await service.recordBookingCharge({ studentId, tenantId, bookingId: new Types.ObjectId(), price: 30, balanceBefore: 80 });

    expect(await BalanceMovementModel.findOne({ type: 'topup' })).toMatchObject({ amount: 80, balanceBefore: 0, balanceAfter: 80 });
    expect(await BalanceMovementModel.findOne({ type: 'booking_charge' })).toMatchObject({ amount: -30, balanceAfter: 50 });
  });

  it('records a refund only once', async () => {
    const refund = { studentId, tenantId, bookingId: new Types.ObjectId(), amount: 30 };

    await service.recordRefund(refund);
    await service.recordRefund(refund);

    expect(await BalanceMovementModel.countDocuments({ type: 'refund' })).toBe(1);
  });
});
