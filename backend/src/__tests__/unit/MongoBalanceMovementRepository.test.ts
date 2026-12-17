import mongoose, { Types } from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { BalanceMovement } from '../../domain/entities/BalanceMovement';
import { BalanceMovementModel } from '../../infrastructure/database/models/BalanceMovementModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { MongoBalanceMovementRepository } from '../../infrastructure/repositories/MongoBalanceMovementRepository';

describe('MongoBalanceMovementRepository', () => {
  let server: MongoMemoryServer;
  const repository = new MongoBalanceMovementRepository();
  const tenantId = new Types.ObjectId().toString();
  const studentId = new Types.ObjectId().toString();

  const movement = (
    overrides: Partial<BalanceMovement> = {},
  ): Omit<BalanceMovement, 'id' | 'createdAt'> => ({
    tenantId,
    studentId,
    type: 'topup',
    amount: 100,
    balanceBefore: 0,
    balanceAfter: 100,
    reason: 'Recarga',
    ...overrides,
  });

  beforeAll(async () => {
    server = await MongoMemoryServer.create();
    await mongoose.connect(server.getUri());
    await BalanceMovementModel.init();
  }, 60000);

  afterEach(async () => {
    await BalanceMovementModel.deleteMany({});
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await server.stop();
  });

  it('creates a movement and returns the entity', async () => {
    const bookingId = new Types.ObjectId().toString();

    const created = await repository.create(movement({ bookingId, createdBy: 'admin-1' }));

    expect(created).toMatchObject({ tenantId, studentId, bookingId, createdBy: 'admin-1' });
    expect(created.id).toBeDefined();
    expect(created.createdAt).toBeInstanceOf(Date);
  });

  it('lists by tenant and student, newest first, paginated', async () => {
    await repository.create(movement({ reason: 'first' }));
    await repository.create(movement({ reason: 'second' }));
    await repository.create(movement({ reason: 'third' }));
    await repository.create(movement({ studentId: new Types.ObjectId().toString() }));
    await repository.create(movement({ tenantId: new Types.ObjectId().toString() }));

    const first = await repository.list({ tenantId, studentId, page: 1, limit: 2 });
    const second = await repository.list({ tenantId, studentId, page: 2, limit: 2 });
    const tenantWide = await repository.list({ tenantId, page: 1, limit: 10 });

    expect(first.total).toBe(3);
    expect(first.items.map((item) => item.reason)).toEqual(['third', 'second']);
    expect(second.items.map((item) => item.reason)).toEqual(['first']);
    expect(tenantWide.total).toBe(4);
  });

  it('allows only one refund per booking', async () => {
    const bookingId = new Types.ObjectId().toString();
    await repository.create(movement({ type: 'booking_charge', bookingId }));
    await repository.create(movement({ type: 'refund', bookingId }));

    await expect(repository.create(movement({ type: 'refund', bookingId }))).rejects.toMatchObject({
      code: 11000,
    });
  });

  it('allows only one opening per tenant and student', async () => {
    await repository.create(movement({ type: 'opening' }));
    await repository.create(movement({ type: 'adjustment' }));
    await repository.create(movement({ type: 'adjustment' }));
    await repository.create(
      movement({ type: 'opening', tenantId: new Types.ObjectId().toString() }),
    );

    await expect(repository.create(movement({ type: 'opening' }))).rejects.toMatchObject({
      code: 11000,
    });
  });

  it('keeps collectedBy and note on payments', () => {
    const payment = new PaymentModel({ collectedBy: 'admin-1', note: 'Efectivo' });

    expect(payment.collectedBy).toBe('admin-1');
    expect(payment.note).toBe('Efectivo');
  });
});
