jest.mock('../../application/middleware/firebaseAuth', () => ({
  firebaseAuthMiddleware: async (
    req: { headers: Record<string, string | string[] | undefined>; user?: { id: string; role: string; uid: string } },
    res: { status: (code: number) => { json: (body: unknown) => void } },
    next: () => void,
  ) => {
    const { AuthUserModel } = require('../../infrastructure/database/models/AuthUserModel') as typeof import('../../infrastructure/database/models/AuthUserModel');
    const user = await AuthUserModel.findOne({ firebaseUid: req.headers['x-test-uid'] });
    if (!user) return res.status(401).json({ error: 'Invalid token' });
    req.user = { id: user._id.toString(), role: user.role, uid: user.firebaseUid as string };
    next();
  },
}));

import { describe, it, beforeAll, afterAll, beforeEach, afterEach, expect, jest } from '@jest/globals';
import { createHash } from 'crypto';
import express from 'express';
import request from 'supertest';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import studentDashboardRoutes from '../../presentation/routes/studentDashboard';
import professorDashboardRoutes from '../../presentation/routes/professorDashboard';
import analyticsRoutes from '../../presentation/routes/analytics';
import adminRoutes from '../../presentation/routes/admin';
import paymentRoutes from '../../presentation/routes/payment';
import { invalidateTenantStatusCache } from '../../application/middleware/tenant';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { TransactionModel } from '../../infrastructure/database/models/TransactionModel';
import { BalanceMovementModel } from '../../infrastructure/database/models/BalanceMovementModel';
import { UserPreferencesModel } from '../../infrastructure/database/models/UserPreferencesModel';
import { CourtLockModel } from '../../infrastructure/database/models/CourtLockModel';

const EVENTS_KEY = 'events_key_suspension_test';
const SUSPENDED_RESPONSE = {
  success: false,
  message: 'Este club está suspendido temporalmente',
  code: 'TENANT_SUSPENDED',
};
const HOUR = 60 * 60 * 1000;

const app = express();
app.use(express.json());
app.use('/api/student-dashboard', studentDashboardRoutes);
app.use('/api/professor-dashboard', professorDashboardRoutes);
app.use('/api/professor-dashboard/analytics', analyticsRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/payments', paymentRoutes);

describe('Club suspendido - integración', () => {
  let mongo: MongoMemoryServer;
  let suspendedClub: Types.ObjectId;
  let activeClub: Types.ObjectId;
  let studentId: Types.ObjectId;
  let professorId: Types.ObjectId;
  let suspendedCourtId: Types.ObjectId;
  let activeCourtId: Types.ObjectId;
  let suspendedScheduleId: Types.ObjectId;
  let suspendedBookingId: Types.ObjectId;
  let suspendedPaymentId: Types.ObjectId;

  const headers = (uid: string, club?: Types.ObjectId): Record<string, string> => {
    const result: Record<string, string> = { 'x-test-uid': uid };
    if (club) result['x-tenant-id'] = club.toString();
    return result;
  };

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  afterEach(() => {
    invalidateTenantStatusCache();
  });

  beforeEach(async () => {
    invalidateTenantStatusCache();
    await AuthUserModel.deleteMany({});
    await StudentModel.deleteMany({});
    await ProfessorModel.deleteMany({});
    await StudentTenantModel.deleteMany({});
    await ProfessorTenantModel.deleteMany({});
    await TenantModel.deleteMany({});
    await CourtModel.deleteMany({});
    await ScheduleModel.deleteMany({});
    await BookingModel.deleteMany({});
    await PaymentModel.deleteMany({});
    await TransactionModel.deleteMany({});
    await BalanceMovementModel.deleteMany({});
    await UserPreferencesModel.deleteMany({});
    await CourtLockModel.deleteMany({});

    const admin = await AuthUserModel.create({
      email: 'admin@test.com',
      name: 'Admin',
      role: 'tenant_admin',
    });
    await AuthUserModel.create({
      email: 'super@test.com',
      name: 'Super',
      role: 'super_admin',
      firebaseUid: 'super-1',
    });

    const paymentsConfig = {
      enableOnlinePayments: true,
      activeProvider: 'wompi' as const,
      wompi: {
        pubKey: 'pub_test',
        eventsKey: EVENTS_KEY,
        integrityKey: 'integrity_test',
        isTest: true,
      },
    };
    const clubs = await TenantModel.create([
      {
        name: 'Club suspendido',
        slug: 'club-suspendido',
        adminUserId: admin._id,
        isActive: false,
        config: {
          basePricing: { individualClass: 50000, groupClass: 40000, courtRental: 50000 },
          payments: paymentsConfig,
        },
      },
      {
        name: 'Club activo',
        slug: 'club-activo',
        adminUserId: admin._id,
        isActive: true,
        config: { basePricing: { individualClass: 50000, groupClass: 40000, courtRental: 50000 } },
      },
    ]);
    suspendedClub = clubs[0]._id;
    activeClub = clubs[1]._id;

    const studentAuth = await AuthUserModel.create({
      email: 'student@test.com',
      name: 'Student',
      role: 'student',
      firebaseUid: 'student-1',
    });
    const student = await StudentModel.create({
      authUserId: studentAuth._id,
      name: 'Student',
      email: 'student@test.com',
      membershipType: 'basic',
    });
    studentId = student._id;

    const professorAuth = await AuthUserModel.create({
      email: 'professor@test.com',
      name: 'Professor',
      role: 'professor',
      firebaseUid: 'professor-1',
    });
    const professor = await ProfessorModel.create({
      authUserId: professorAuth._id,
      name: 'Professor',
      email: 'professor@test.com',
      phone: '1',
      hourlyRate: 50000,
      experienceYears: 5,
    });
    professorId = professor._id;

    await StudentTenantModel.create([
      { studentId, tenantId: suspendedClub, balance: 500000, isActive: true },
      { studentId, tenantId: activeClub, balance: 500000, isActive: true },
    ]);
    await ProfessorTenantModel.create([
      { professorId, tenantId: suspendedClub, isActive: true },
      { professorId, tenantId: activeClub, isActive: true },
    ]);

    const courts = await CourtModel.create([
      { name: 'Cancha suspendida', tenantId: suspendedClub, type: 'tennis', price: 50000, isActive: true },
      { name: 'Cancha activa', tenantId: activeClub, type: 'tennis', price: 50000, isActive: true },
    ]);
    suspendedCourtId = courts[0]._id;
    activeCourtId = courts[1]._id;

    const start = new Date(Date.now() + 24 * HOUR);
    start.setUTCMinutes(0, 0, 0);
    const end = new Date(start.getTime() + HOUR);
    const schedule = await ScheduleModel.create({
      tenantId: suspendedClub,
      professorId,
      date: start,
      startTime: start,
      endTime: end,
      isAvailable: true,
      status: 'pending',
    });
    suspendedScheduleId = schedule._id;

    const booking = await BookingModel.create({
      tenantId: suspendedClub,
      scheduleId: schedule._id,
      studentId,
      professorId,
      serviceType: 'individual_class',
      price: 60000,
      status: 'confirmed',
      bookingDate: start,
    });
    suspendedBookingId = booking._id;

    const payment = await PaymentModel.create({
      tenantId: suspendedClub,
      studentId,
      professorId,
      bookingId: booking._id,
      amount: 60000,
      date: new Date(),
      status: 'paid',
      method: 'cash',
    });
    suspendedPaymentId = payment._id;

    await BalanceMovementModel.create({
      tenantId: suspendedClub,
      studentId,
      type: 'topup',
      amount: 100000,
      balanceBefore: 0,
      balanceAfter: 100000,
      reason: 'Recarga de saldo',
      method: 'card',
      paymentId: payment._id,
    });
  });

  it('muestra el club inactivo en las listas con tenantActive=false y lo excluye de available y directory', async () => {
    const studentTenants = await request(app)
      .get('/api/student-dashboard/tenants')
      .set(headers('student-1'));
    expect(studentTenants.status).toBe(200);
    const studentSuspended = (studentTenants.body.items as Array<Record<string, unknown>>).find(
      (item) => item.id === suspendedClub.toString(),
    );
    expect(studentSuspended).toMatchObject({ tenantActive: false, isActive: true });
    expect(
      (studentTenants.body.items as Array<Record<string, unknown>>).find(
        (item) => item.id === activeClub.toString(),
      ),
    ).toMatchObject({ tenantActive: true });

    const professorTenants = await request(app)
      .get('/api/professor-dashboard/tenants')
      .set(headers('professor-1'));
    expect(professorTenants.status).toBe(200);
    expect(
      (professorTenants.body.items as Array<Record<string, unknown>>).find(
        (item) => item.id === suspendedClub.toString(),
      ),
    ).toMatchObject({ tenantActive: false, isActive: true });

    const available = await request(app)
      .get('/api/student-dashboard/tenants/available')
      .set(headers('student-1'));
    expect(available.status).toBe(200);
    const availableIds = (available.body.items as Array<Record<string, unknown>>).map((item) => item.id);
    expect(availableIds).toContain(activeClub.toString());
    expect(availableIds).not.toContain(suspendedClub.toString());

    const directory = await request(app)
      .get('/api/student-dashboard/tenants/directory')
      .set(headers('student-1'));
    expect(directory.status).toBe(200);
    const directoryIds = (directory.body.data as Array<Record<string, unknown>>).map((item) => item.id);
    expect(directoryIds).toContain(activeClub.toString());
    expect(directoryIds).not.toContain(suspendedClub.toString());
  });

  it('permite fijar un club suspendido del que el usuario es miembro como club activo', async () => {
    const studentSet = await request(app)
      .post('/api/student-dashboard/active-tenant')
      .set(headers('student-1'))
      .send({ tenantId: suspendedClub.toString() });
    expect(studentSet.status).toBe(200);
    expect(studentSet.body.tenantId).toBe(suspendedClub.toString());

    const studentGet = await request(app)
      .get('/api/student-dashboard/active-tenant')
      .set(headers('student-1'));
    expect(studentGet.status).toBe(200);
    expect(studentGet.body).toMatchObject({
      tenantId: suspendedClub.toString(),
      isActive: false,
    });

    const professorSet = await request(app)
      .post('/api/professor-dashboard/active-tenant')
      .set(headers('professor-1'))
      .send({ tenantId: suspendedClub.toString() });
    expect(professorSet.status).toBe(200);
    expect(professorSet.body.tenantId).toBe(suspendedClub.toString());
  });

  it('permite las lecturas del alumno en un club suspendido', async () => {
    const bookings = await request(app)
      .get('/api/student-dashboard/bookings')
      .set(headers('student-1', suspendedClub));
    expect(bookings.status).toBe(200);
    expect(bookings.body.items).toHaveLength(1);
    expect(bookings.body.items[0]).toMatchObject({
      id: suspendedBookingId.toString(),
      status: 'confirmed',
    });

    const payments = await request(app)
      .get('/api/student-dashboard/payments/history')
      .set(headers('student-1', suspendedClub));
    expect(payments.status).toBe(200);
    expect(payments.body.items).toHaveLength(1);
    expect(payments.body.items[0].id).toBe(suspendedPaymentId.toString());

    const movements = await request(app)
      .get('/api/student-dashboard/balance-movements')
      .set(headers('student-1', suspendedClub));
    expect(movements.status).toBe(200);
    expect(movements.body.success).toBe(true);
    expect(movements.body.data.items).toHaveLength(1);
  });

  it('bloquea las escrituras del alumno con TENANT_SUSPENDED sin crear reservas ni transacciones', async () => {
    const start = new Date(Date.now() + 48 * HOUR);
    start.setUTCMinutes(0, 0, 0);
    const end = new Date(start.getTime() + HOUR);

    const bookCourt = await request(app)
      .post('/api/student-dashboard/book-court')
      .set(headers('student-1', suspendedClub))
      .send({
        courtId: suspendedCourtId.toString(),
        startTime: start.toISOString(),
        endTime: end.toISOString(),
      });
    expect(bookCourt.status).toBe(403);
    expect(bookCourt.body).toEqual(SUSPENDED_RESPONSE);

    const bookLesson = await request(app)
      .post('/api/student-dashboard/book-lesson')
      .set(headers('student-1', suspendedClub))
      .send({
        scheduleId: suspendedScheduleId.toString(),
        serviceType: 'individual_class',
      });
    expect(bookLesson.status).toBe(403);
    expect(bookLesson.body).toEqual(SUSPENDED_RESPONSE);

    const cancel = await request(app)
      .post(`/api/student-dashboard/bookings/${suspendedBookingId.toString()}/cancel`)
      .set(headers('student-1', suspendedClub));
    expect(cancel.status).toBe(403);
    expect(cancel.body).toEqual(SUSPENDED_RESPONSE);

    const initPayment = await request(app)
      .post('/api/payments/init')
      .set(headers('student-1', suspendedClub))
      .send({ amount: 50000, currency: 'COP' });
    expect(initPayment.status).toBe(403);
    expect(initPayment.body).toEqual(SUSPENDED_RESPONSE);

    expect(await BookingModel.countDocuments({ tenantId: suspendedClub })).toBe(1);
    expect(await TransactionModel.countDocuments({ tenantId: suspendedClub })).toBe(0);
    const booking = await BookingModel.findById(suspendedBookingId);
    expect(booking?.status).toBe('confirmed');
    const schedule = await ScheduleModel.findById(suspendedScheduleId);
    expect(schedule?.isAvailable).toBe(true);
  });

  it('mantiene vivas las reservas futuras después de suspender el club', async () => {
    await TenantModel.findByIdAndUpdate(suspendedClub, { $set: { isActive: true } });
    invalidateTenantStatusCache(suspendedClub.toString());
    await TenantModel.findByIdAndUpdate(suspendedClub, { $set: { isActive: false } });
    invalidateTenantStatusCache(suspendedClub.toString());

    const response = await request(app)
      .get('/api/student-dashboard/bookings')
      .set(headers('student-1', suspendedClub));

    expect(response.status).toBe(200);
    expect(response.body.items).toHaveLength(1);
    expect(response.body.items[0]).toMatchObject({
      id: suspendedBookingId.toString(),
      status: 'confirmed',
    });
    const booking = await BookingModel.findById(suspendedBookingId);
    expect(booking?.status).toBe('confirmed');
    expect(booking?.bookingDate?.getTime()).toBeGreaterThan(Date.now());
  });

  it('procesa el webhook Wompi de un pago iniciado antes de la suspensión y lo acredita', async () => {
    const reference = 'TRX-SUSPENDED-1';
    await TransactionModel.create({
      tenantId: suspendedClub,
      studentId,
      reference,
      amount: 50000,
      currency: 'COP',
      status: 'PENDING',
      gateway: 'WOMPI',
      metadata: {},
    });

    const transactionData = {
      id: 'wompi-tx-1',
      status: 'APPROVED',
      amount_in_cents: 5000000,
      reference,
      currency: 'COP',
      customer_email: 'student@test.com',
      payment_method_type: 'CARD',
    };
    const timestamp = 1700000000;
    const checksum = createHash('sha256')
      .update(`${transactionData.id}${transactionData.status}${transactionData.amount_in_cents}${timestamp}${EVENTS_KEY}`)
      .digest('hex');

    const response = await request(app)
      .post('/api/payments/webhooks/wompi')
      .send({
        data: { transaction: transactionData },
        timestamp,
        signature: { checksum },
      });

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: 'ok' });

    const transaction = await TransactionModel.findOne({ reference });
    expect(transaction?.status).toBe('APPROVED');

    const payment = await PaymentModel.findOne({ externalReference: reference });
    expect(payment).toMatchObject({ status: 'paid', amount: 50000, method: 'card', isOnline: true });

    const movement = await BalanceMovementModel.findOne({ paymentId: payment?._id, type: 'topup' });
    expect(movement).toMatchObject({ amount: 50000, type: 'topup' });
    expect(movement?.tenantId.toString()).toBe(suspendedClub.toString());
  });

  it('suspende y reactiva el club de inmediato vía super admin sin invalidar la caché a mano', async () => {
    const start = new Date(Date.now() + 72 * HOUR);
    start.setUTCMinutes(0, 0, 0);
    const end = new Date(start.getTime() + HOUR);

    const created = await request(app)
      .post('/api/student-dashboard/book-court')
      .set(headers('student-1', activeClub))
      .send({
        courtId: activeCourtId.toString(),
        startTime: start.toISOString(),
        endTime: end.toISOString(),
      });
    expect(created.status).toBe(201);

    const deactivated = await request(app)
      .patch(`/api/admin/tenants/${activeClub.toString()}/deactivate`)
      .set(headers('super-1'));
    expect(deactivated.status).toBe(200);
    expect(deactivated.body).toMatchObject({ isActive: false });

    const nextStart = new Date(start.getTime() + 2 * HOUR);
    const blocked = await request(app)
      .post('/api/student-dashboard/book-court')
      .set(headers('student-1', activeClub))
      .send({
        courtId: activeCourtId.toString(),
        startTime: nextStart.toISOString(),
        endTime: new Date(nextStart.getTime() + HOUR).toISOString(),
      });
    expect(blocked.status).toBe(403);
    expect(blocked.body).toEqual(SUSPENDED_RESPONSE);
    expect(await BookingModel.countDocuments({ tenantId: activeClub })).toBe(1);

    const activated = await request(app)
      .patch(`/api/admin/tenants/${activeClub.toString()}/activate`)
      .set(headers('super-1'));
    expect(activated.status).toBe(200);
    expect(activated.body).toMatchObject({ isActive: true });

    const restored = await request(app)
      .post('/api/student-dashboard/book-court')
      .set(headers('student-1', activeClub))
      .send({
        courtId: activeCourtId.toString(),
        startTime: nextStart.toISOString(),
        endTime: new Date(nextStart.getTime() + HOUR).toISOString(),
      });
    expect(restored.status).toBe(201);
    expect(await BookingModel.countDocuments({ tenantId: activeClub })).toBe(2);
  });

  it('bloquea escrituras del profesor sin header, con club suspendido o con tenantId de otro club', async () => {
    const start = new Date(Date.now() + 120 * HOUR);
    start.setUTCMinutes(0, 0, 0);
    const payload = {
      date: start.toISOString(),
      startTime: start.toISOString(),
      endTime: new Date(start.getTime() + HOUR).toISOString(),
    };

    const withoutHeader = await request(app)
      .post('/api/professor-dashboard/schedules')
      .set(headers('professor-1'))
      .send({ ...payload, tenantId: suspendedClub.toString() });
    expect(withoutHeader.status).toBe(400);

    const mismatchedClub = await request(app)
      .post('/api/professor-dashboard/schedules')
      .set(headers('professor-1', activeClub))
      .send({ ...payload, tenantId: suspendedClub.toString() });
    expect(mismatchedClub.status).toBe(400);

    const suspendedHeader = await request(app)
      .post('/api/professor-dashboard/schedules')
      .set(headers('professor-1', suspendedClub))
      .send({ ...payload, tenantId: suspendedClub.toString() });
    expect(suspendedHeader.status).toBe(403);
    expect(suspendedHeader.body).toEqual(SUSPENDED_RESPONSE);

    const batchWithoutHeader = await request(app)
      .post('/api/professor-dashboard/schedules/batch')
      .set(headers('professor-1'))
      .send({ tenantId: suspendedClub.toString(), schedules: [payload] });
    expect(batchWithoutHeader.status).toBe(400);

    const batchMismatch = await request(app)
      .post('/api/professor-dashboard/schedules/batch')
      .set(headers('professor-1', activeClub))
      .send({ tenantId: suspendedClub.toString(), schedules: [payload] });
    expect(batchMismatch.status).toBe(400);

    const deleteWithForeignHeader = await request(app)
      .delete(`/api/professor-dashboard/schedules/${suspendedScheduleId.toString()}`)
      .set(headers('professor-1', activeClub));
    expect(deleteWithForeignHeader.status).toBe(403);

    expect(await ScheduleModel.countDocuments({ tenantId: suspendedClub })).toBe(1);
    expect(await ScheduleModel.countDocuments({ tenantId: activeClub })).toBe(0);
  });

  it('bloquea la analítica del profesor sin header o con club suspendido', async () => {
    const withoutHeader = await request(app)
      .get('/api/professor-dashboard/analytics/overview')
      .set(headers('professor-1'));
    expect(withoutHeader.status).toBe(400);

    const suspended = await request(app)
      .get('/api/professor-dashboard/analytics/overview')
      .set(headers('professor-1', suspendedClub));
    expect(suspended.status).toBe(403);
    expect(suspended.body).toEqual(SUSPENDED_RESPONSE);
  });

  it('crea la reserva desde el webhook Wompi con bookingInfo aunque el club esté suspendido', async () => {
    const reference = 'TRX-SUSPENDED-BOOKING-1';
    const start = new Date(Date.now() + 144 * HOUR);
    start.setUTCMinutes(0, 0, 0);
    const schedule = await ScheduleModel.create({
      tenantId: suspendedClub,
      professorId,
      date: start,
      startTime: start,
      endTime: new Date(start.getTime() + HOUR),
      isAvailable: true,
      status: 'pending',
    });
    await TransactionModel.create({
      tenantId: suspendedClub,
      studentId,
      reference,
      amount: 50000,
      currency: 'COP',
      status: 'PENDING',
      gateway: 'WOMPI',
      metadata: {
        bookingInfo: {
          scheduleId: schedule._id.toString(),
          serviceType: 'individual_class',
          price: 50000,
        },
      },
    });

    const transactionData = {
      id: 'wompi-tx-booking-1',
      status: 'APPROVED',
      amount_in_cents: 5000000,
      reference,
      currency: 'COP',
      customer_email: 'student@test.com',
      payment_method_type: 'CARD',
    };
    const timestamp = 1700000000;
    const checksum = createHash('sha256')
      .update(`${transactionData.id}${transactionData.status}${transactionData.amount_in_cents}${timestamp}${EVENTS_KEY}`)
      .digest('hex');

    const response = await request(app)
      .post('/api/payments/webhooks/wompi')
      .send({
        data: { transaction: transactionData },
        timestamp,
        signature: { checksum },
      });

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: 'ok' });

    const booking = await BookingModel.findOne({ scheduleId: schedule._id });
    expect(booking).toMatchObject({
      tenantId: suspendedClub,
      studentId,
      serviceType: 'individual_class',
      status: 'confirmed',
    });
    const payment = await PaymentModel.findOne({ externalReference: reference });
    expect(payment?.bookingId?.toString()).toBe(booking?._id?.toString());
    expect(payment).toMatchObject({ status: 'paid', method: 'card', isOnline: true });
  });

  it('permite a un usuario de dos clubes seguir operando el club activo cuando el otro está suspendido', async () => {
    const start = new Date(Date.now() + 96 * HOUR);
    start.setUTCMinutes(0, 0, 0);
    const end = new Date(start.getTime() + HOUR);

    const blocked = await request(app)
      .post('/api/student-dashboard/book-court')
      .set(headers('student-1', suspendedClub))
      .send({
        courtId: suspendedCourtId.toString(),
        startTime: start.toISOString(),
        endTime: end.toISOString(),
      });
    expect(blocked.status).toBe(403);
    expect(blocked.body).toEqual(SUSPENDED_RESPONSE);

    const allowed = await request(app)
      .post('/api/student-dashboard/book-court')
      .set(headers('student-1', activeClub))
      .send({
        courtId: activeCourtId.toString(),
        startTime: start.toISOString(),
        endTime: end.toISOString(),
      });
    expect(allowed.status).toBe(201);
    expect(allowed.body).toMatchObject({
      courtId: activeCourtId.toString(),
      serviceType: 'court_rental',
    });
    const created = await BookingModel.findById(allowed.body.id);
    expect(created?.tenantId.toString()).toBe(activeClub.toString());
    expect(created?.studentId.toString()).toBe(studentId.toString());
  });
});
