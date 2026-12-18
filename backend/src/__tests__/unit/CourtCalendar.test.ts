/**
 * Spec 007: calendario diario de canchas (caso de uso y endpoint con BD en memoria).
 */
import { afterAll, beforeAll, beforeEach, describe, expect, it, jest } from '@jest/globals';
import { Request, Response } from 'express';
import mongoose, { Types } from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { CourtAdminController } from '../../application/controllers/CourtAdminController';
import { GetCourtCalendarUseCase } from '../../application/use-cases/GetCourtCalendarUseCase';
import { CourtCalendarRepository } from '../../domain/repositories/CourtCalendarRepository';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { CourtBlockModel } from '../../infrastructure/database/models/CourtBlockModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';

describe('GetCourtCalendarUseCase', () => {
  it('agrupa reservas y bloqueos por cancha y devuelve canchas vacías', async () => {
    const repo: jest.Mocked<CourtCalendarRepository> = {
      listCourts: jest.fn<CourtCalendarRepository['listCourts']>().mockResolvedValue([
        { id: 'c1', name: 'Cancha 1', isActive: true },
        { id: 'c2', name: 'Cancha 2', isActive: false },
      ]),
      listBookingsInRange: jest.fn<CourtCalendarRepository['listBookingsInRange']>().mockResolvedValue([
        { id: 'b1', courtId: 'c1', startTime: new Date('2031-01-10T10:00:00Z'), endTime: new Date('2031-01-10T11:00:00Z'), status: 'confirmed', studentName: 'Ana', type: 'court_rental' },
      ]),
      listBlocksInRange: jest.fn<CourtCalendarRepository['listBlocksInRange']>().mockResolvedValue([
        { id: 'k1', courtId: 'c1', startTime: new Date('2031-01-10T12:00:00Z'), endTime: new Date('2031-01-10T13:00:00Z'), reason: 'Lluvia' },
      ]),
    };
    const result = await new GetCourtCalendarUseCase(repo).execute({ tenantId: 't1', date: '2031-01-10' });

    expect(repo.listBookingsInRange).toHaveBeenCalledWith('t1', new Date('2031-01-10T00:00:00.000Z'), new Date('2031-01-11T00:00:00.000Z'));
    expect(result.date).toBe('2031-01-10');
    expect(result.courts[0].reservations).toHaveLength(1);
    expect(result.courts[0].reservations[0]).not.toHaveProperty('courtId');
    expect(result.courts[0].blocks[0].reason).toBe('Lluvia');
    expect(result.courts[1]).toEqual({ id: 'c2', name: 'Cancha 2', isActive: false, reservations: [], blocks: [] });
  });
});

describe('CourtAdminController.getCalendar', () => {
  let mongo: MongoMemoryServer;
  let controller: CourtAdminController;
  const tenantId = new Types.ObjectId();
  const otherTenantId = new Types.ObjectId();
  let courtId: Types.ObjectId;
  let studentId: Types.ObjectId;

  const at = (hour: number, day = 10) => new Date(Date.UTC(2031, 0, day, hour, 0, 0));

  const call = async (query: Record<string, string>, tenant: string = tenantId.toString()) => {
    const res = { status: jest.fn(), json: jest.fn() } as unknown as jest.Mocked<Response>;
    res.status.mockReturnValue(res);
    await controller.getCalendar({ tenantId: tenant, query } as unknown as Request, res);
    const status = res.status.mock.calls[0]?.[0] ?? 200;
    const body = res.json.mock.calls[0][0] as { success: boolean; data?: any; message?: string };
    return { status, body };
  };

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
    controller = new CourtAdminController();
  });

  beforeEach(async () => {
    await Promise.all([
      BookingModel.deleteMany({}),
      CourtModel.deleteMany({}),
      CourtBlockModel.deleteMany({}),
      StudentModel.deleteMany({}),
    ]);
    courtId = (await CourtModel.create({ tenantId, name: 'Cancha 1', price: 10, isActive: true }))._id;
    studentId = (await StudentModel.create({ authUserId: new Types.ObjectId(), name: 'Ana', email: 'a@t.com', membershipType: 'basic' }))._id;
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  const book = (start: Date, end: Date, status: 'pending' | 'confirmed' | 'cancelled' = 'confirmed', tenant = tenantId, court = courtId) =>
    BookingModel.create({ tenantId: tenant, studentId, courtId: court, serviceType: 'court_rental', price: 10, status, bookingDate: start, endTime: end });

  it('devuelve reservas activas y bloqueos del día por cancha', async () => {
    const booking = await book(at(10), at(11));
    await book(at(14), at(15), 'cancelled');
    await book(at(10, 11), at(11, 11));
    await CourtBlockModel.create({ tenantId, courtId, startTime: at(16), endTime: at(18), reason: 'Mantenimiento', createdBy: new Types.ObjectId() });

    const { status, body } = await call({ date: '2031-01-10' });

    expect(status).toBe(200);
    expect(body.success).toBe(true);
    expect(body.data.date).toBe('2031-01-10');
    expect(body.data.courts).toHaveLength(1);
    const court = body.data.courts[0];
    expect(court).toMatchObject({ id: courtId.toString(), name: 'Cancha 1', isActive: true });
    expect(court.reservations).toEqual([
      { id: booking._id.toString(), startTime: at(10), endTime: at(11), status: 'confirmed', studentName: 'Ana', type: 'court_rental' },
    ]);
    expect(court.blocks).toEqual([
      { id: expect.any(String), startTime: at(16), endTime: at(18), reason: 'Mantenimiento' },
    ]);
  });

  it('incluye una reserva de 2 h que empezó antes del día y sigue en curso', async () => {
    const booking = await book(new Date(Date.UTC(2031, 0, 9, 23, 0, 0)), at(1));
    const { body } = await call({ date: '2031-01-10' });
    expect(body.data.courts[0].reservations.map((r: { id: string }) => r.id)).toEqual([booking._id.toString()]);
  });

  it('día sin datos devuelve la cancha con listas vacías', async () => {
    const { status, body } = await call({ date: '2031-02-01' });
    expect(status).toBe(200);
    expect(body.data.courts).toEqual([{ id: courtId.toString(), name: 'Cancha 1', isActive: true, reservations: [], blocks: [] }]);
  });

  it('rechaza fechas inválidas o ausentes con 400', async () => {
    for (const query of [{ date: '2031-13-45' }, { date: 'hoy' }, {}]) {
      const { status, body } = await call(query);
      expect(status).toBe(400);
      expect(body.success).toBe(false);
    }
  });

  it('exige tenant', async () => {
    const { status } = await call({ date: '2031-01-10' }, '');
    expect(status).toBe(400);
  });

  it('aísla por tenant', async () => {
    const otherCourt = (await CourtModel.create({ tenantId: otherTenantId, name: 'Ajena', price: 10, isActive: true }))._id;
    await book(at(9), at(10), 'confirmed', otherTenantId, otherCourt);
    await CourtBlockModel.create({ tenantId: otherTenantId, courtId: otherCourt, startTime: at(12), endTime: at(13), createdBy: new Types.ObjectId() });

    const { body } = await call({ date: '2031-01-10' });

    expect(body.data.courts).toHaveLength(1);
    expect(body.data.courts[0].name).toBe('Cancha 1');
    expect(body.data.courts[0].reservations).toEqual([]);
    expect(body.data.courts[0].blocks).toEqual([]);
  });
});
