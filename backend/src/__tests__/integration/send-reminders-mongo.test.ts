/**
 * Spec 006: SendRemindersUseCase contra MongoDB en memoria (selección de
 * ventana con BookingModel real, reclamo atómico e idempotencia entre corridas).
 */
import { describe, it, beforeAll, beforeEach, afterAll, expect, jest } from '@jest/globals';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { MongoReminderBookingRepository } from '../../infrastructure/repositories/MongoReminderBookingRepository';
import { SendRemindersUseCase } from '../../application/use-cases/SendRemindersUseCase';
import { NotificationPort } from '../../domain/services/NotificationPort';
import { clubNow } from '../../domain/services/ClubTime';

const NOW = new Date('2026-12-15T10:00:00.000Z');
const HOUR_MS = 60 * 60 * 1000;
const base = clubNow(NOW).getTime();
const hoursFromNow = (hours: number) => new Date(base + hours * HOUR_MS);

describe('SendRemindersUseCase con MongoDB', () => {
  let mongo: MongoMemoryServer;
  let tenantId: Types.ObjectId;
  let studentId: Types.ObjectId;
  let notifications: jest.Mocked<NotificationPort>;
  let useCase: SendRemindersUseCase;

  const createBooking = async (overrides: Record<string, unknown> = {}) => {
    return BookingModel.create({
      tenantId,
      studentId,
      scheduleId: new Types.ObjectId(),
      professorId: new Types.ObjectId(),
      serviceType: 'individual_class',
      price: 50000,
      status: 'confirmed',
      bookingDate: hoursFromNow(23.5),
      ...overrides,
    });
  };

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
    tenantId = new Types.ObjectId();
    studentId = new Types.ObjectId();
    notifications = {
      sendBookingReminder: jest.fn(),
      sendBookingCancelled: jest.fn(),
    } as unknown as jest.Mocked<NotificationPort>;
    notifications.sendBookingReminder.mockResolvedValue('sent');
    notifications.sendBookingCancelled.mockResolvedValue(undefined);
    useCase = new SendRemindersUseCase({
      bookings: new MongoReminderBookingRepository(),
      notifications,
    });
  });

  beforeEach(async () => {
    await BookingModel.deleteMany({});
    notifications.sendBookingReminder.mockClear();
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  it('reclama y envía solo las confirmadas en la ventana, una vez por reserva', async () => {
    await createBooking();
    await createBooking({ bookingDate: hoursFromNow(30) });
    await createBooking({ status: 'pending' });
    await createBooking({ status: 'cancelled', cancelledAt: new Date(), cancelledBy: 'student' });
    await createBooking({ reminderSentAt: new Date() });

    const result = await useCase.execute({ now: NOW });

    expect(result).toEqual({ selected: 1, claimed: 1, sent: 1, failed: 0, skipped: 0 });
    expect(notifications.sendBookingReminder).toHaveBeenCalledTimes(1);
    expect(notifications.sendBookingReminder).toHaveBeenCalledWith(
      expect.objectContaining({ studentId: studentId.toString(), startsAt: hoursFromNow(23.5) }),
    );
  });

  it('usa schedule.startTime como inicio de la clase, no la fecha del día', async () => {
    const schedule = await ScheduleModel.create({
      tenantId,
      professorId: new Types.ObjectId(),
      date: hoursFromNow(18),
      startTime: hoursFromNow(23.5),
      endTime: hoursFromNow(24.5),
      isAvailable: false,
    });
    await createBooking({ scheduleId: schedule._id, bookingDate: hoursFromNow(18) });

    const result = await useCase.execute({ now: NOW });

    expect(result.sent).toBe(1);
    expect(notifications.sendBookingReminder).toHaveBeenCalledWith(
      expect.objectContaining({ startsAt: hoursFromNow(23.5) }),
    );
  });

  it('no selecciona la clase cuando schedule.startTime está fuera de la ventana', async () => {
    const schedule = await ScheduleModel.create({
      tenantId,
      professorId: new Types.ObjectId(),
      date: hoursFromNow(18),
      startTime: hoursFromNow(30),
      endTime: hoursFromNow(31),
      isAvailable: false,
    });
    await createBooking({ scheduleId: schedule._id, bookingDate: hoursFromNow(23.5) });

    const result = await useCase.execute({ now: NOW });

    expect(result).toEqual({ selected: 0, claimed: 0, sent: 0, failed: 0, skipped: 0 });
    expect(notifications.sendBookingReminder).not.toHaveBeenCalled();
  });

  it('una segunda ejecución no envía más correos (idempotencia persistente)', async () => {
    const booking = await createBooking();

    await useCase.execute({ now: NOW });
    const second = await useCase.execute({ now: NOW });

    const stored = await BookingModel.findById(booking._id).lean();
    expect(stored?.reminderSentAt).not.toBeNull();
    expect(second).toEqual({ selected: 0, claimed: 0, sent: 0, failed: 0, skipped: 0 });
    expect(notifications.sendBookingReminder).toHaveBeenCalledTimes(1);
  });

  it('ignora por completo las reservas canceladas', async () => {
    const booking = await createBooking();
    await BookingModel.updateOne(
      { _id: booking._id },
      { $set: { status: 'cancelled', cancelledAt: new Date(), cancelledBy: 'admin' } },
    );

    const result = await useCase.execute({ now: NOW });

    expect(result).toEqual({ selected: 0, claimed: 0, sent: 0, failed: 0, skipped: 0 });
    expect(notifications.sendBookingReminder).not.toHaveBeenCalled();
    const stored = await BookingModel.findById(booking._id).lean();
    expect(stored?.reminderSentAt).toBeUndefined();
  });
});
