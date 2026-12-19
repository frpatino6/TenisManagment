import { afterAll, beforeAll, beforeEach, describe, expect, it, jest } from '@jest/globals';
import mongoose, { Types } from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { TenantService } from '../../application/services/TenantService';
import { BookingService } from '../../application/services/BookingService';
import { BookingConflictError } from '../../domain/errors/BookingErrors';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { CourtLockModel } from '../../infrastructure/database/models/CourtLockModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { CourtBlockModel } from '../../infrastructure/database/models/CourtBlockModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';

describe('BookingService atomic bookings', () => {
  let mongo: MongoMemoryServer;
  let service: BookingService;
  const tenantId = new Types.ObjectId();
  const professorId = new Types.ObjectId();
  let courtId: Types.ObjectId;
  let studentIds: Types.ObjectId[];

  const at = (hour: number) => new Date(Date.UTC(2030, 0, 10, hour, 0, 0));

  const rent = (student: Types.ObjectId, start: number, end: number) =>
    service.createBooking({
      tenantId,
      studentId: student,
      courtId,
      startTime: at(start),
      endTime: at(end),
      serviceType: 'court_rental',
      price: 0,
    });

  const createSchedule = () =>
    ScheduleModel.create({
      tenantId,
      professorId,
      date: at(9),
      startTime: at(9),
      endTime: at(10),
      isAvailable: true,
    });

  const lesson = (student: Types.ObjectId, scheduleId: Types.ObjectId) =>
    service.createBooking({
      tenantId,
      studentId: student,
      scheduleId,
      serviceType: 'individual_class',
      price: 0,
    });

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
    await CourtLockModel.init();
    service = new BookingService();
  });

  beforeEach(async () => {
    jest.restoreAllMocks();
    jest.spyOn(TenantService.prototype, 'getTenantById').mockResolvedValue(null);
    jest.spyOn(TenantService.prototype, 'addStudentToTenant').mockResolvedValue(undefined as never);
    await Promise.all([
      BookingModel.deleteMany({}),
      ScheduleModel.deleteMany({}),
      CourtModel.deleteMany({}),
      CourtLockModel.deleteMany({}),
      CourtBlockModel.deleteMany({}),
      PaymentModel.deleteMany({}),
      StudentModel.deleteMany({}),
      StudentTenantModel.deleteMany({}),
    ]);
    const court = await CourtModel.create({ tenantId, name: 'Cancha 1', price: 0, isActive: true });
    courtId = court._id;
    const students = await StudentModel.insertMany(
      [1, 2, 3, 4].map(n => ({ authUserId: new Types.ObjectId(), name: `S${n}`, email: `s${n}@t.com`, membershipType: 'basic' }))
    );
    studentIds = students.map(s => s._id);
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  it('allows only one of two simultaneous rentals for the same slot', async () => {
    const results = await Promise.allSettled([rent(studentIds[0], 10, 11), rent(studentIds[1], 10, 11)]);

    expect(results.filter(r => r.status === 'fulfilled')).toHaveLength(1);
    const rejected = results.find(r => r.status === 'rejected') as PromiseRejectedResult;
    expect(rejected.reason).toBeInstanceOf(BookingConflictError);
    expect(await BookingModel.countDocuments({ courtId })).toBe(1);
  });

  it('allows only one of several simultaneous rentals for overlapping slots', async () => {
    const results = await Promise.allSettled([
      rent(studentIds[0], 10, 12),
      rent(studentIds[1], 11, 13),
      rent(studentIds[2], 11, 12),
      rent(studentIds[3], 10, 13),
    ]);

    expect(results.filter(r => r.status === 'fulfilled')).toHaveLength(1);
    expect(await BookingModel.countDocuments({ courtId })).toBe(1);
  });

  it('keeps non-overlapping simultaneous rentals working', async () => {
    const results = await Promise.allSettled([rent(studentIds[0], 8, 9), rent(studentIds[1], 9, 10)]);

    expect(results.every(r => r.status === 'fulfilled')).toBe(true);
    expect(await BookingModel.countDocuments({ courtId })).toBe(2);
  });

  it('releases the court lock after booking', async () => {
    await rent(studentIds[0], 8, 9);
    await rent(studentIds[1], 9, 10);

    expect(await BookingModel.countDocuments({ courtId })).toBe(2);
  });

  it('allows only one of two simultaneous lessons on the same schedule', async () => {
    const schedule = await createSchedule();

    const results = await Promise.allSettled([
      lesson(studentIds[0], schedule._id),
      lesson(studentIds[1], schedule._id),
    ]);

    expect(results.filter(r => r.status === 'fulfilled')).toHaveLength(1);
    const rejected = results.find(r => r.status === 'rejected') as PromiseRejectedResult;
    expect(rejected.reason).toBeInstanceOf(BookingConflictError);
    expect(await BookingModel.countDocuments({ scheduleId: schedule._id })).toBe(1);
  });

  it('reverts the schedule when the booking cannot be created', async () => {
    const schedule = await createSchedule();
    jest.spyOn(BookingModel, 'create').mockRejectedValueOnce(new Error('fallo'));

    await expect(lesson(studentIds[0], schedule._id)).rejects.toThrow('fallo');

    const reverted = await ScheduleModel.findById(schedule._id);
    expect(reverted?.isAvailable).toBe(true);
    expect(reverted?.studentId).toBeUndefined();
  });

  const createCourtSchedule = (hour: number) =>
    ScheduleModel.create({
      tenantId,
      professorId,
      courtId,
      date: at(hour),
      startTime: at(hour),
      endTime: at(hour + 1),
      isAvailable: true,
    });

  it('rejects a lesson with an assigned court that overlaps a court block', async () => {
    const schedule = await createCourtSchedule(14);
    await CourtBlockModel.create({
      tenantId,
      courtId,
      startTime: at(13),
      endTime: at(15),
      reason: 'maintenance',
      createdBy: new Types.ObjectId(),
    });

    await expect(lesson(studentIds[0], schedule._id)).rejects.toBeInstanceOf(BookingConflictError);

    expect(await BookingModel.countDocuments({ courtId })).toBe(0);
    const untouched = await ScheduleModel.findById(schedule._id);
    expect(untouched?.isAvailable).toBe(true);
  });

  it('allows only one of two simultaneous lessons that share the assigned court and slot', async () => {
    const first = await createCourtSchedule(16);
    const second = await createCourtSchedule(16);

    const results = await Promise.allSettled([
      lesson(studentIds[0], first._id),
      lesson(studentIds[1], second._id),
    ]);

    expect(results.filter(r => r.status === 'fulfilled')).toHaveLength(1);
    const rejected = results.find(r => r.status === 'rejected') as PromiseRejectedResult;
    expect(rejected.reason).toBeInstanceOf(BookingConflictError);
    expect(await BookingModel.countDocuments({ courtId })).toBe(1);
  });

  it('rejects a lesson with an assigned court that overlaps a court rental', async () => {
    const schedule = await createCourtSchedule(18);
    await rent(studentIds[0], 18, 19);

    await expect(lesson(studentIds[1], schedule._id)).rejects.toBeInstanceOf(BookingConflictError);
  });

  it('rejects new bookings when the club is inactive and keeps existing data', async () => {
    jest.spyOn(TenantService.prototype, 'getTenantById').mockResolvedValue({ isActive: false } as never);
    const before = await BookingModel.countDocuments({});

    await expect(rent(studentIds[0], 13, 14)).rejects.toThrow('El club no está activo');
    expect(await BookingModel.countDocuments({})).toBe(before);
  });

  it('books a zero-price court for free without touching balance or creating payments', async () => {
    jest.spyOn(TenantService.prototype, 'getTenantById').mockResolvedValue({
      isActive: true,
      config: { payments: { enableOnlinePayments: true, activeProvider: 'wompi', wompi: { pubKey: 'pub_test' } } },
    } as never);

    const booking = await rent(studentIds[0], 11, 12);

    expect(booking.price).toBe(0);
    const studentTenant = await StudentTenantModel.findOne({ studentId: studentIds[0], tenantId });
    expect(studentTenant?.balance ?? 0).toBe(0);
    expect(await PaymentModel.countDocuments({ bookingId: booking._id })).toBe(0);
  });
});
