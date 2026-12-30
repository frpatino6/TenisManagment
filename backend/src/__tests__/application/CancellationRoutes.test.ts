/**
 * Spec 004: rutas de cancelación (estudiante, admin y profesor) contra MongoDB en memoria.
 * La autenticación Firebase se sustituye por un middleware que resuelve el usuario por el header x-test-uid.
 */
jest.mock('../../application/middleware/firebaseAuth', () => ({
  firebaseAuthMiddleware: async (req: any, res: any, next: any) => {
    const { AuthUserModel } = require('../../infrastructure/database/models/AuthUserModel');
    const user = await AuthUserModel.findOne({ firebaseUid: req.headers['x-test-uid'] });
    if (!user) return res.status(401).json({ error: 'Invalid token' });
    req.user = { id: user._id.toString(), role: user.role, uid: user.firebaseUid };
    next();
  },
}));

import { describe, it, beforeAll, beforeEach, afterAll, expect, jest } from '@jest/globals';
import express from 'express';
import request from 'supertest';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import studentDashboardRoutes from '../../presentation/routes/studentDashboard';
import professorDashboardRoutes from '../../presentation/routes/professorDashboard';
import tenantRoutes from '../../presentation/routes/tenant';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { TenantAdminModel } from '../../infrastructure/database/models/TenantAdminModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { clubNow } from '../../domain/services/ClubTime';

const HOUR = 60 * 60 * 1000;
const PRICE = 50000;

describe('Rutas de cancelación', () => {
  let mongo: MongoMemoryServer;
  const app = express();
  app.use(express.json());
  app.use('/api/student-dashboard', studentDashboardRoutes);
  app.use('/api/professor-dashboard', professorDashboardRoutes);
  app.use('/api/tenant', tenantRoutes);

  let clubA: Types.ObjectId;
  let clubB: Types.ObjectId;
  let student1: Types.ObjectId;
  let student2: Types.ObjectId;
  let professor1: Types.ObjectId;
  let professor2: Types.ObjectId;

  const createUser = async (role: 'student' | 'professor' | 'tenant_admin', uid: string) =>
    AuthUserModel.create({ email: `${uid}@test.com`, name: uid, role, firebaseUid: uid });

  const createSchedule = (startsInHours: number, owner = professor1, student: Types.ObjectId | undefined = student1) =>
    ScheduleModel.create({
      tenantId: clubA,
      professorId: owner,
      studentId: student,
      date: new Date(clubNow().getTime() + startsInHours * HOUR),
      startTime: new Date(clubNow().getTime() + startsInHours * HOUR),
      endTime: new Date(clubNow().getTime() + (startsInHours + 1) * HOUR),
      isAvailable: !student,
      status: 'confirmed',
    });

  const createBooking = (
    scheduleId: Types.ObjectId,
    overrides: Record<string, unknown> = {},
    studentId: Types.ObjectId = student1,
  ) =>
    BookingModel.create({
      tenantId: clubA,
      studentId,
      professorId: professor1,
      scheduleId,
      serviceType: 'individual_class',
      price: PRICE,
      status: 'confirmed',
      ...overrides,
    });

  const payCash = (bookingId: Types.ObjectId, studentId: Types.ObjectId = student1) =>
    PaymentModel.create({
      tenantId: clubA,
      studentId,
      professorId: professor1,
      bookingId,
      amount: PRICE,
      date: new Date(),
      status: 'paid',
      method: 'cash',
    });

  const asStudent = (uid = 'student-1', club: Types.ObjectId | null = clubA) => {
    const headers: Record<string, string> = { 'x-test-uid': uid };
    if (club) headers['x-tenant-id'] = club.toString();
    return headers;
  };

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
  });

  beforeEach(async () => {
    await Promise.all(
      [
        AuthUserModel, StudentModel, ProfessorModel, ProfessorTenantModel, StudentTenantModel,
        TenantModel, TenantAdminModel, BookingModel, PaymentModel, ScheduleModel,
      ].map((model) => model.deleteMany({})),
    );

    const adminUser = await createUser('tenant_admin', 'admin-1');
    const clubs = await TenantModel.create([
      { name: 'Club A', slug: 'club-a', adminUserId: adminUser._id, config: { basePricing: { individualClass: 1000 } } },
      { name: 'Club B', slug: 'club-b', adminUserId: adminUser._id },
    ]);
    clubA = clubs[0]._id;
    clubB = clubs[1]._id;
    await TenantAdminModel.create({ tenantId: clubA, adminUserId: adminUser._id });

    const students: Types.ObjectId[] = [];
    for (const uid of ['student-1', 'student-2']) {
      const auth = await createUser('student', uid);
      const student = await StudentModel.create({
        authUserId: auth._id, name: uid, email: `${uid}@test.com`, membershipType: 'basic',
      });
      await StudentTenantModel.create({ studentId: student._id, tenantId: clubA });
      students.push(student._id);
    }
    [student1, student2] = students;

    const professors: Types.ObjectId[] = [];
    for (const uid of ['professor-1', 'professor-2']) {
      const auth = await createUser('professor', uid);
      const professor = await ProfessorModel.create({
        authUserId: auth._id, name: uid, email: `${uid}@test.com`, phone: '1', hourlyRate: 1, experienceYears: 1,
      });
      await ProfessorTenantModel.create({ professorId: professor._id, tenantId: clubA });
      professors.push(professor._id);
    }
    [professor1, professor2] = professors;
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  describe('estudiante', () => {
    it.each([
      ['GET', 'cancellation-preview'],
      ['POST', 'cancel'],
    ])('%s %s responde 400 sin X-Tenant-ID', async (method, path) => {
      const schedule = await createSchedule(48);
      const booking = await createBooking(schedule._id);

      const res = await (request(app) as any)[method.toLowerCase()](`/api/student-dashboard/bookings/${booking.id}/${path}`)
        .set(asStudent('student-1', null));

      expect(res.status).toBe(400);
      expect(res.body.success).toBe(false);
    });

    it('responde 400 con un id inválido', async () => {
      const res = await request(app).post('/api/student-dashboard/bookings/no-es-id/cancel').set(asStudent());

      expect(res.status).toBe(400);
      expect(res.body.success).toBe(false);
    });

    it('responde 403 a un usuario que no es estudiante', async () => {
      const schedule = await createSchedule(48);
      const booking = await createBooking(schedule._id);

      const res = await request(app)
        .post(`/api/student-dashboard/bookings/${booking.id}/cancel`)
        .set({ 'x-test-uid': 'professor-1', 'x-tenant-id': clubA.toString() });

      expect(res.status).toBe(403);
    });

    it('responde 403 con la reserva de otro estudiante y no la modifica', async () => {
      const schedule = await createSchedule(48);
      const booking = await createBooking(schedule._id);

      const res = await request(app)
        .post(`/api/student-dashboard/bookings/${booking.id}/cancel`)
        .set(asStudent('student-2'));

      expect(res.status).toBe(403);
      expect((await BookingModel.findById(booking._id))?.status).toBe('confirmed');
    });

    it('responde 404 con la reserva de otro club', async () => {
      const schedule = await createSchedule(48);
      const booking = await createBooking(schedule._id, { tenantId: clubB });

      const res = await request(app).post(`/api/student-dashboard/bookings/${booking.id}/cancel`).set(asStudent());

      expect(res.status).toBe(404);
    });

    it('responde 409 si la reserva ya está cancelada', async () => {
      const schedule = await createSchedule(48);
      const booking = await createBooking(schedule._id, { status: 'cancelled', refundStatus: 'done' });

      const res = await request(app).post(`/api/student-dashboard/bookings/${booking.id}/cancel`).set(asStudent());

      expect(res.status).toBe(409);
      expect(res.body.success).toBe(false);
    });

    it('responde 409 si la reserva ya empezó', async () => {
      const schedule = await createSchedule(-1);
      const booking = await createBooking(schedule._id);

      const res = await request(app).post(`/api/student-dashboard/bookings/${booking.id}/cancel`).set(asStudent());

      expect(res.status).toBe(409);
    });

    it('la vista previa informa la devolución dentro del plazo y no modifica nada', async () => {
      const schedule = await createSchedule(48);
      const booking = await createBooking(schedule._id);
      await payCash(booking._id);

      const res = await request(app)
        .get(`/api/student-dashboard/bookings/${booking.id}/cancellation-preview`)
        .set(asStudent());

      expect(res.status).toBe(200);
      expect(res.body).toEqual({
        success: true,
        data: { allowed: true, withinWindow: true, windowHours: 24, paidAmount: PRICE, refundAmount: PRICE },
      });
      expect((await BookingModel.findById(booking._id))?.status).toBe('confirmed');
    });

    it('la vista previa indica que no hay devolución fuera del plazo configurado', async () => {
      await TenantModel.updateOne({ _id: clubA }, { $set: { 'config.cancellationPolicy': { windowHours: 72 } } });
      const schedule = await createSchedule(48);
      const booking = await createBooking(schedule._id);
      await payCash(booking._id);

      const res = await request(app)
        .get(`/api/student-dashboard/bookings/${booking.id}/cancellation-preview`)
        .set(asStudent());

      expect(res.body.data).toMatchObject({ withinWindow: false, windowHours: 72, refundAmount: 0, paidAmount: PRICE });
    });

    it('cancela, devuelve lo pagado al saldo y libera el horario', async () => {
      const schedule = await createSchedule(48);
      const booking = await createBooking(schedule._id);
      await payCash(booking._id);

      const res = await request(app).post(`/api/student-dashboard/bookings/${booking.id}/cancel`).set(asStudent());

      expect(res.status).toBe(200);
      expect(res.body.data).toEqual({
        bookingId: booking.id,
        status: 'cancelled',
        refundedAmount: PRICE,
        withinWindow: true,
      });
      expect((await StudentTenantModel.findOne({ studentId: student1, tenantId: clubA }))?.balance).toBe(PRICE);
      expect((await ScheduleModel.findById(schedule._id))?.isAvailable).toBe(true);
    });

    it('ignora un monto enviado en el body', async () => {
      const schedule = await createSchedule(48);
      const booking = await createBooking(schedule._id);

      const res = await request(app)
        .post(`/api/student-dashboard/bookings/${booking.id}/cancel`)
        .set(asStudent())
        .send({ refundAmount: 999999, tenantId: clubB.toString() });

      expect(res.status).toBe(200);
      expect(res.body.data.refundedAmount).toBe(0);
    });
  });

  describe('admin', () => {
    const adminHeaders = () => ({ 'x-test-uid': 'admin-1', 'x-tenant-id': clubA.toString() });

    it('cancela con motivo y devuelve todo aunque falten pocas horas', async () => {
      const schedule = await createSchedule(1);
      const booking = await createBooking(schedule._id);
      await payCash(booking._id);

      const res = await request(app)
        .patch(`/api/tenant/bookings/${booking.id}/cancel`)
        .set(adminHeaders())
        .send({ reason: 'Lluvia' });

      expect(res.status).toBe(200);
      expect(res.body.data).toMatchObject({ bookingId: booking.id, status: 'cancelled', refundedAmount: PRICE });
      expect(await BookingModel.findById(booking._id)).toMatchObject({
        cancelledBy: 'admin',
        cancellationReason: 'Lluvia',
      });
    });

    it('responde 409 con una reserva completada', async () => {
      const schedule = await createSchedule(1);
      const booking = await createBooking(schedule._id, { status: 'completed' });

      const res = await request(app).patch(`/api/tenant/bookings/${booking.id}/cancel`).set(adminHeaders());

      expect(res.status).toBe(409);
    });

    it('responde 404 con la reserva de otro club', async () => {
      const schedule = await createSchedule(1);
      const booking = await createBooking(schedule._id, { tenantId: clubB });

      const res = await request(app).patch(`/api/tenant/bookings/${booking.id}/cancel`).set(adminHeaders());

      expect(res.status).toBe(404);
    });

    it('responde 400 con un id inválido', async () => {
      const res = await request(app).patch('/api/tenant/bookings/xyz/cancel').set(adminHeaders());

      expect(res.status).toBe(400);
    });
  });

  describe('PUT /api/tenant/me', () => {
    const update = (cancellationPolicy: unknown) =>
      request(app)
        .put('/api/tenant/me')
        .set({ 'x-test-uid': 'admin-1', 'x-tenant-id': clubA.toString() })
        .send({ config: { cancellationPolicy } });

    it.each([[1], [73], [2.5], ['24'], [null]])('rechaza windowHours %p con 400', async (windowHours) => {
      const res = await update({ windowHours });

      expect(res.status).toBe(400);
      expect(res.body.success).toBe(false);
    });

    it('guarda un plazo válido sin perder el resto de la configuración', async () => {
      const res = await update({ windowHours: 48 });

      expect(res.status).toBe(200);
      const tenant = await TenantModel.findById(clubA).lean();
      expect(tenant?.config?.cancellationPolicy?.windowHours).toBe(48);
      expect(tenant?.config?.basePricing?.individualClass).toBe(1000);
    });
  });

  describe('profesor', () => {
    const professorHeaders = (uid = 'professor-1') => ({ 'x-test-uid': uid, 'x-tenant-id': clubA.toString() });

    it.each([
      ['/schedules/:id/cancel-booking'],
      ['/schedule/:id/cancel'],
    ])('PUT %s devuelve todo y no crea Payment aunque llegue penaltyAmount', async (path) => {
      const schedule = await createSchedule(1);
      const booking = await createBooking(schedule._id);
      await payCash(booking._id);
      const paymentsBefore = await PaymentModel.countDocuments({});

      const res = await request(app)
        .put(`/api/professor-dashboard${path.replace(':id', schedule.id)}`)
        .set(professorHeaders())
        .send({ reason: 'Lesión', penaltyAmount: 20000 });

      expect(res.status).toBe(200);
      expect(res.body.data).toMatchObject({ bookingId: booking.id, refundedAmount: PRICE, scheduleId: schedule.id });
      expect(await PaymentModel.countDocuments({})).toBe(paymentsBefore);
      expect(await PaymentModel.countDocuments({ amount: 20000 })).toBe(0);
      expect((await StudentTenantModel.findOne({ studentId: student1, tenantId: clubA }))?.balance).toBe(PRICE);
    });

    it('responde 403 si el horario es de otro profesor', async () => {
      const schedule = await createSchedule(1);
      await createBooking(schedule._id);

      const res = await request(app)
        .put(`/api/professor-dashboard/schedules/${schedule.id}/cancel-booking`)
        .set(professorHeaders('professor-2'));

      expect(res.status).toBe(403);
    });

    it('responde 409 si el horario no tiene una reserva vigente', async () => {
      const schedule = await createSchedule(1, professor1, undefined);
      await createBooking(schedule._id, { status: 'cancelled', refundStatus: 'done' });

      const res = await request(app)
        .put(`/api/professor-dashboard/schedules/${schedule.id}/cancel-booking`)
        .set(professorHeaders());

      expect(res.status).toBe(409);
    });
  });

  describe('horario cancelado y reservado de nuevo', () => {
    const professorHeaders = { 'x-test-uid': 'professor-1', 'x-tenant-id': '' };

    const scheduleWithOldAndNewBooking = async (startsInHours = 48) => {
      const schedule = await createSchedule(startsInHours, professor1, student2);
      const oldBooking = await createBooking(schedule._id, {
        status: 'cancelled',
        refundStatus: 'none',
        createdAt: new Date(Date.now() - 24 * HOUR),
      });
      const newBooking = await createBooking(schedule._id, { status: 'confirmed' }, student2);
      professorHeaders['x-tenant-id'] = clubA.toString();
      return { schedule, oldBooking, newBooking };
    };

    it('completar la clase afecta la reserva nueva y no la cancelada anterior', async () => {
      const { schedule, oldBooking, newBooking } = await scheduleWithOldAndNewBooking(-2);

      const res = await request(app)
        .put(`/api/professor-dashboard/schedules/${schedule.id}/complete`)
        .set(professorHeaders)
        .send({});

      expect(res.status).toBe(200);
      expect(res.body.bookingId).toBe(newBooking.id);
      expect((await BookingModel.findById(newBooking._id))?.status).toBe('completed');
      expect((await BookingModel.findById(oldBooking._id))?.status).toBe('cancelled');
    });

    it('cancelar afecta la reserva nueva y devuelve su pago', async () => {
      const { schedule, oldBooking, newBooking } = await scheduleWithOldAndNewBooking();
      await payCash(newBooking._id, student2);

      const res = await request(app)
        .put(`/api/professor-dashboard/schedules/${schedule.id}/cancel-booking`)
        .set(professorHeaders)
        .send({});

      expect(res.status).toBe(200);
      expect(res.body.data).toMatchObject({ bookingId: newBooking.id, refundedAmount: PRICE });
      expect((await BookingModel.findById(newBooking._id))?.status).toBe('cancelled');
      expect((await BookingModel.findById(oldBooking._id))?.refundedAmount).toBeUndefined();
    });

    it('completar responde 409 sin tocar el horario si no hay reserva vigente', async () => {
      const schedule = await createSchedule(-2, professor1, student2);
      await createBooking(schedule._id, { status: 'cancelled', refundStatus: 'none' });

      const res = await request(app)
        .put(`/api/professor-dashboard/schedules/${schedule.id}/complete`)
        .set({ 'x-test-uid': 'professor-1', 'x-tenant-id': clubA.toString() })
        .send({});

      expect(res.status).toBe(409);
      expect((await ScheduleModel.findById(schedule._id))?.status).toBe('confirmed');
    });
  });
});
