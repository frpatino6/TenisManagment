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
});
