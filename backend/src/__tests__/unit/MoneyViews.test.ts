/**
 * Spec 005 (tarea 4b): analítica, alumno e historial de saldo sobre datos reales.
 */
import { describe, it, beforeAll, beforeEach, afterAll, expect, jest } from '@jest/globals';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import { AnalyticsController } from '../../application/controllers/AnalyticsController';
import { StudentDashboardController } from '../../application/controllers/StudentDashboardController';
import { TenantAdminController } from '../../application/controllers/TenantAdminController';
import { TenantService } from '../../application/services/TenantService';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { BalanceMovementModel } from '../../infrastructure/database/models/BalanceMovementModel';

describe('money views', () => {
  let mongo: MongoMemoryServer;
  const tenantId = new Types.ObjectId();
  const studentId = new Types.ObjectId();
  const studentAuthId = new Types.ObjectId();
  const professorId = new Types.ObjectId();
  const professorAuthId = new Types.ObjectId();
  const adminId = new Types.ObjectId();

  const respond = () => ({ status: jest.fn().mockReturnThis(), json: jest.fn() });
  const body = <T>(res: ReturnType<typeof respond>) => res.json.mock.calls[0][0] as T;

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

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
  });

  beforeEach(async () => {
    await Promise.all([
      PaymentModel.deleteMany({}),
      ProfessorModel.deleteMany({}),
      StudentModel.deleteMany({}),
      AuthUserModel.deleteMany({}),
      StudentTenantModel.deleteMany({}),
      BalanceMovementModel.deleteMany({}),
    ]);
    await ProfessorModel.collection.insertOne({ _id: professorId, authUserId: professorAuthId });
    await AuthUserModel.collection.insertOne({ _id: studentAuthId, firebaseUid: 'student-uid', email: 'a@test.com' });
    await AuthUserModel.collection.insertOne({ _id: adminId, name: 'Admin Uno', email: 'b@test.com' });
    await StudentModel.collection.insertOne({ _id: studentId, authUserId: studentAuthId, name: 'Ana', balance: 140 });
    await StudentTenantModel.collection.insertOne({ tenantId, studentId });
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  describe('professor analytics', () => {
    it('counts paid payments including wallet, with the same filter in both periods', async () => {
      const now = new Date();
      const lastMonth = new Date(now.getFullYear(), now.getMonth() - 1, 15);
      await pay(100);
      await pay(50, { method: 'wallet' });
      await pay(20, { status: 'pending' });
      await pay(100, { date: lastMonth });
      await pay(500, { date: lastMonth, status: 'pending' });
      const res = respond();

      await new AnalyticsController().getOverview(
        { user: { id: professorAuthId.toString() }, query: { period: 'month' } } as never,
        res as never
      );

      const { metrics } = body<{ metrics: Array<{ value: string; change: string | null }> }>(res);
      expect(metrics[0].value).toBe(`$${(150).toLocaleString()}`);
      expect(metrics[0].change).toBe('+50%');
    });
  });

  describe('student total spent', () => {
    it('excludes wallet and pending with and without a club', async () => {
      await pay(100);
      await pay(40, { method: 'wallet' });
      await pay(20, { status: 'pending' });
      const controller = new StudentDashboardController();

      for (const club of [tenantId.toString(), undefined]) {
        const res = respond();
        await controller.getStudentInfo(
          { user: { uid: 'student-uid' }, tenantId: club } as never,
          res as never
        );
        expect(body<{ totalSpent: number }>(res).totalSpent).toBe(100);
      }
    });
  });

  describe('balance movements', () => {
    const movement = (overrides: Record<string, unknown> = {}) =>
      BalanceMovementModel.create({
        tenantId,
        studentId,
        type: 'adjustment',
        amount: 10,
        balanceBefore: 0,
        balanceAfter: 10,
        reason: 'Ajuste',
        note: 'interna',
        createdBy: adminId.toString(),
        ...overrides,
      });

    const adminList = async (id: string, query: Record<string, string> = {}) => {
      const res = respond();
      await new TenantAdminController(new TenantService()).listStudentBalanceMovements(
        { tenantId: tenantId.toString(), params: { id }, query } as never,
        res as never
      );
      return res;
    };

    const studentList = async (query: Record<string, string> = {}) => {
      const res = respond();
      await new StudentDashboardController().getBalanceMovements(
        { user: { uid: 'student-uid' }, tenantId: tenantId.toString(), query } as never,
        res as never
      );
      return res;
    };

    type Page = { data: { total: number; limit: number; items: Array<Record<string, unknown>> } };

    it('returns the club history with the author name to the admin', async () => {
      await movement();
      await movement({ tenantId: new Types.ObjectId() });

      const { data } = body<Page>(await adminList(studentId.toString()));

      expect(data.total).toBe(1);
      expect(data.items[0]).toMatchObject({ createdByName: 'Admin Uno', note: 'interna' });
      expect(data.items[0]).not.toHaveProperty('createdBy');
      expect(data.items[0]).not.toHaveProperty('tenantId');
    });

    it('hides the admin and the note from the student and paginates', async () => {
      await movement();
      await movement();
      await movement({ studentId: new Types.ObjectId() });

      const { data } = body<Page>(await studentList({ limit: '1' }));

      expect(data).toMatchObject({ total: 2, limit: 1 });
      expect(data.items).toHaveLength(1);
      expect(data.items[0]).not.toHaveProperty('createdBy');
      expect(data.items[0]).not.toHaveProperty('createdByName');
      expect(data.items[0]).not.toHaveProperty('note');
    });

    it('rejects a student of another club and an invalid query', async () => {
      expect((await adminList(new Types.ObjectId().toString())).status).toHaveBeenCalledWith(404);
      expect((await adminList(studentId.toString(), { limit: '500' })).status).toHaveBeenCalledWith(400);
      expect((await studentList({ page: '0' })).status).toHaveBeenCalledWith(400);
    });
  });
});
