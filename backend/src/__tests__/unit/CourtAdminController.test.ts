/**
 * Spec 007: endpoints admin de borrado seguro y bloqueos de cancha (BD en memoria).
 */
import { afterAll, beforeAll, beforeEach, describe, expect, it, jest } from '@jest/globals';
import { Request, Response } from 'express';
import mongoose, { Types } from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { TenantService } from '../../application/services/TenantService';
import { BookingService } from '../../application/services/BookingService';
import { CourtAdminController } from '../../application/controllers/CourtAdminController';
import { BookingConflictError } from '../../domain/errors/BookingErrors';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { CourtBlockModel } from '../../infrastructure/database/models/CourtBlockModel';
import { CourtLockModel } from '../../infrastructure/database/models/CourtLockModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { GetOnboardingStatusUseCase } from '../../application/use-cases/GetOnboardingStatusUseCase';

describe('CourtAdminController', () => {
  let mongo: MongoMemoryServer;
  let controller: CourtAdminController;
  const tenantId = new Types.ObjectId();
  const otherTenantId = new Types.ObjectId();
  const adminId = new Types.ObjectId().toString();
  let courtId: Types.ObjectId;
  let otherCourtId: Types.ObjectId;
  let studentId: Types.ObjectId;

  const at = (hour: number) => new Date(Date.UTC(2031, 0, 10, hour, 0, 0));

  const run = async (
    handler: (req: Request, res: Response) => Promise<void>,
    req: Partial<Request> & { user?: { id: string } }
  ) => {
    const res = { status: jest.fn(), json: jest.fn() } as unknown as jest.Mocked<Response>;
    res.status.mockReturnValue(res);
    await handler({ tenantId: tenantId.toString(), params: {}, query: {}, body: {}, user: { id: adminId }, ...req } as unknown as Request, res);
    const status = res.status.mock.calls[0]?.[0] ?? 200;
    const body = res.json.mock.calls[0][0] as { success: boolean; message?: string; data?: any };
    return { status, body };
  };

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
    await CourtLockModel.init();
    controller = new CourtAdminController();
  });

  beforeEach(async () => {
    jest.restoreAllMocks();
    jest.spyOn(TenantService.prototype, 'getTenantById').mockResolvedValue(null);
    jest.spyOn(TenantService.prototype, 'addStudentToTenant').mockResolvedValue(undefined as never);
    await Promise.all([
      BookingModel.deleteMany({}),
      CourtModel.deleteMany({}),
      CourtBlockModel.deleteMany({}),
      CourtLockModel.deleteMany({}),
      StudentModel.deleteMany({}),
    ]);
    courtId = (await CourtModel.create({ tenantId, name: 'Cancha 1', price: 10, isActive: true }))._id;
    otherCourtId = (await CourtModel.create({ tenantId: otherTenantId, name: 'Ajena', price: 10, isActive: true }))._id;
    studentId = (await StudentModel.create({ authUserId: new Types.ObjectId(), name: 'Ana', email: 'a@t.com', membershipType: 'basic' }))._id;
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  const book = (start: Date, end: Date, status: 'pending' | 'confirmed' | 'cancelled' = 'confirmed') =>
    BookingModel.create({
      tenantId, studentId, courtId, serviceType: 'court_rental', price: 10, status, bookingDate: start, endTime: end,
    });

  describe('deleteCourt', () => {
    it('borra una cancha sin reservas (200)', async () => {
      const { status, body } = await run(controller.deleteCourt, { params: { id: courtId.toString() } as never });
      expect(status).toBe(200);
      expect(body.success).toBe(true);
      expect(await CourtModel.findById(courtId)).toBeNull();
    });

    it('devuelve 409 con mensaje claro si hay reservas futuras activas', async () => {
      await book(new Date(Date.now() + 86400000), new Date(Date.now() + 90000000), 'pending');
      const { status, body } = await run(controller.deleteCourt, { params: { id: courtId.toString() } as never });
      expect(status).toBe(409);
      expect(body).toEqual({ success: false, message: 'La cancha tiene reservas futuras; desactívala en su lugar' });
      expect(await CourtModel.findById(courtId)).not.toBeNull();
    });

    it('el historial pasado y las reservas canceladas no bloquean', async () => {
      await book(new Date(Date.now() - 172800000), new Date(Date.now() - 169200000), 'confirmed');
      await book(new Date(Date.now() + 86400000), new Date(Date.now() + 90000000), 'cancelled');
      const { status } = await run(controller.deleteCourt, { params: { id: courtId.toString() } as never });
      expect(status).toBe(200);
    });

    it('devuelve 409 si hay una reserva de 2 h en curso que empezó hace 90 min', async () => {
      await book(new Date(Date.now() - 90 * 60000), new Date(Date.now() + 30 * 60000));
      const { status } = await run(controller.deleteCourt, { params: { id: courtId.toString() } as never });
      expect(status).toBe(409);
      expect(await CourtModel.findById(courtId)).not.toBeNull();
    });

    it('devuelve 409 y no borra si la cancha está bloqueada por el lock', async () => {
      await CourtLockModel.create({ courtId, owner: 'otro', expiresAt: new Date(Date.now() + 60000) });
      const { status } = await run(controller.deleteCourt, { params: { id: courtId.toString() } as never });
      expect(status).toBe(409);
      expect(await CourtModel.findById(courtId)).not.toBeNull();
    });

    it('no permite borrar una cancha de otro tenant (404)', async () => {
      const { status } = await run(controller.deleteCourt, { params: { id: otherCourtId.toString() } as never });
      expect(status).toBe(404);
      expect(await CourtModel.findById(otherCourtId)).not.toBeNull();
    });

    it('rechaza un id inválido con 400 y sin tenant con 400', async () => {
      expect((await run(controller.deleteCourt, { params: { id: 'x' } as never })).status).toBe(400);
      expect((await run(controller.deleteCourt, { params: { id: courtId.toString() } as never, tenantId: undefined })).status).toBe(400);
    });
  });

  describe('createBlock', () => {
    const params = () => ({ id: courtId.toString() } as never);

    it('crea el bloqueo (201) usando el tenant del contexto y no el del body', async () => {
      const { status, body } = await run(controller.createBlock, {
        params: params(),
        body: { startTime: at(10).toISOString(), endTime: at(12).toISOString(), reason: 'Lluvia', tenantId: otherTenantId.toString() },
      });
      expect(status).toBe(201);
      expect(body.data.tenantId).toBe(tenantId.toString());
      expect(body.data.createdBy).toBe(adminId);
      expect(await CourtBlockModel.countDocuments({ tenantId, courtId })).toBe(1);
    });

    it('rechaza fin <= inicio y fechas inválidas con 400', async () => {
      const bad = await run(controller.createBlock, { params: params(), body: { startTime: at(12).toISOString(), endTime: at(10).toISOString() } });
      expect(bad.status).toBe(400);
      const invalid = await run(controller.createBlock, { params: params(), body: { startTime: 'no', endTime: 'no' } });
      expect(invalid.status).toBe(400);
      expect(await CourtBlockModel.countDocuments({})).toBe(0);
    });

    it('responde 409 listando reservas y no crea el bloqueo ni cancela reservas', async () => {
      const booking = await book(at(11), at(12), 'confirmed');
      const { status, body } = await run(controller.createBlock, {
        params: params(),
        body: { startTime: at(10).toISOString(), endTime: at(13).toISOString() },
      });
      expect(status).toBe(409);
      expect(body.success).toBe(false);
      expect(body.data.conflicts).toEqual([
        expect.objectContaining({ bookingId: booking._id.toString(), studentName: 'Ana' }),
      ]);
      expect(await CourtBlockModel.countDocuments({})).toBe(0);
      expect((await BookingModel.findById(booking._id))?.status).toBe('confirmed');
    });

    it('responde 409 con una reserva de 2 h que empezó 90 min antes del bloqueo', async () => {
      const booking = await book(new Date(at(10).getTime() - 90 * 60000), new Date(at(10).getTime() + 30 * 60000));
      const { status, body } = await run(controller.createBlock, {
        params: params(),
        body: { startTime: at(10).toISOString(), endTime: at(11).toISOString() },
      });
      expect(status).toBe(409);
      expect(body.data.conflicts).toEqual([expect.objectContaining({ bookingId: booking._id.toString() })]);
      expect(await CourtBlockModel.countDocuments({})).toBe(0);
    });

    it('responde 409 y no crea el bloqueo si la cancha está bloqueada por el lock', async () => {
      await CourtLockModel.create({ courtId, owner: 'otro', expiresAt: new Date(Date.now() + 60000) });
      const { status } = await run(controller.createBlock, {
        params: params(),
        body: { startTime: at(10).toISOString(), endTime: at(11).toISOString() },
      });
      expect(status).toBe(409);
      expect(await CourtBlockModel.countDocuments({})).toBe(0);
    });

    it('libera el lock tras crear el bloqueo', async () => {
      await run(controller.createBlock, { params: params(), body: { startTime: at(10).toISOString(), endTime: at(11).toISOString() } });
      expect(await CourtLockModel.countDocuments({ expiresAt: { $gt: new Date() } })).toBe(0);
    });

    it('una reserva cancelada o fuera de rango no genera conflicto', async () => {
      await book(at(11), at(12), 'cancelled');
      await book(at(14), at(15), 'confirmed');
      const { status } = await run(controller.createBlock, {
        params: params(),
        body: { startTime: at(10).toISOString(), endTime: at(13).toISOString() },
      });
      expect(status).toBe(201);
    });

    it('404 para una cancha de otro tenant', async () => {
      const { status } = await run(controller.createBlock, {
        params: { id: otherCourtId.toString() } as never,
        body: { startTime: at(10).toISOString(), endTime: at(12).toISOString() },
      });
      expect(status).toBe(404);
    });

    it('401 si no hay usuario autenticado', async () => {
      const { status } = await run(controller.createBlock, {
        params: params(),
        user: undefined,
        body: { startTime: at(10).toISOString(), endTime: at(12).toISOString() },
      });
      expect(status).toBe(401);
    });
  });

  describe('listBlocks y deleteBlock', () => {
    const createBlock = (start: number, end: number, tId = tenantId, cId = courtId) =>
      CourtBlockModel.create({ tenantId: tId, courtId: cId, startTime: at(start), endTime: at(end), createdBy: new Types.ObjectId() });

    it('lista solo los bloqueos del tenant y cancha, con filtro from/to', async () => {
      await createBlock(8, 9);
      await createBlock(14, 16);
      await createBlock(14, 16, otherTenantId, otherCourtId);
      const all = await run(controller.listBlocks, { params: { id: courtId.toString() } as never });
      expect(all.status).toBe(200);
      expect(all.body.data).toHaveLength(2);
      const filtered = await run(controller.listBlocks, {
        params: { id: courtId.toString() } as never,
        query: { from: at(12).toISOString(), to: at(20).toISOString() } as never,
      });
      expect(filtered.body.data).toHaveLength(1);
    });

    it('400 con query inválida y 404 con cancha ajena', async () => {
      expect((await run(controller.listBlocks, { params: { id: courtId.toString() } as never, query: { from: 'zzz' } as never })).status).toBe(400);
      expect((await run(controller.listBlocks, { params: { id: otherCourtId.toString() } as never })).status).toBe(404);
    });

    it('elimina un bloqueo propio (200) y no uno de otro tenant (404)', async () => {
      const own = await createBlock(8, 9);
      const foreign = await createBlock(8, 9, otherTenantId, otherCourtId);
      const ok = await run(controller.deleteBlock, { params: { id: courtId.toString(), blockId: own._id.toString() } as never });
      expect(ok.status).toBe(200);
      const denied = await run(controller.deleteBlock, { params: { id: courtId.toString(), blockId: foreign._id.toString() } as never });
      expect(denied.status).toBe(404);
      expect(await CourtBlockModel.findById(foreign._id)).not.toBeNull();
    });
  });

  describe('integración con la disponibilidad', () => {
    let service: BookingService;

    beforeEach(async () => {
      const onboardingStatus = {
        execute: jest.fn().mockResolvedValue({
          steps: { profile: true, hours: true, courts: true, pricing: true, professors: true },
          completedAt: at(0),
          isComplete: true,
        }),
      } as unknown as GetOnboardingStatusUseCase;
      service = new BookingService(onboardingStatus);
      await CourtBlockModel.create({ tenantId, courtId, startTime: at(10), endTime: at(12), createdBy: new Types.ObjectId() });
    });

    it('isCourtAvailable es falso en una franja que cruza un bloqueo y verdadero fuera', async () => {
      expect(await service.isCourtAvailable(tenantId, courtId, at(11), at(13))).toBe(false);
      expect(await service.isCourtAvailable(tenantId, courtId, at(9), at(11))).toBe(false);
      expect(await service.isCourtAvailable(tenantId, courtId, at(12), at(13))).toBe(true);
      expect(await service.isCourtAvailable(tenantId, courtId, at(8), at(10))).toBe(true);
    });

    it('el bloqueo de otro tenant no afecta', async () => {
      expect(await service.isCourtAvailable(otherTenantId, otherCourtId, at(11), at(12))).toBe(true);
    });

    it('createBooking rechaza con BookingConflictError (409) sobre un bloqueo', async () => {
      await expect(
        service.createBooking({ tenantId, studentId, courtId, startTime: at(11), endTime: at(12), serviceType: 'court_rental', price: 0 })
      ).rejects.toBeInstanceOf(BookingConflictError);
      expect(await BookingModel.countDocuments({})).toBe(0);
    });

    it('rescheduleBooking rechaza mover una reserva sobre un bloqueo y permite fuera', async () => {
      const booking = await book(at(15), at(16));
      await expect(service.rescheduleBooking(tenantId, booking._id, at(11), at(12))).rejects.toBeInstanceOf(BookingConflictError);
      const moved = await service.rescheduleBooking(tenantId, booking._id, at(13), at(14));
      expect(moved.bookingDate).toEqual(at(13));
      expect(await CourtLockModel.countDocuments({ expiresAt: { $gt: new Date() } })).toBe(0);
    });

    it('rescheduleBooking rechaza con BookingConflictError sobre otra reserva y libera el lock', async () => {
      await book(at(13), at(14));
      const booking = await book(at(15), at(16));
      await expect(service.rescheduleBooking(tenantId, booking._id, at(13), at(14))).rejects.toBeInstanceOf(BookingConflictError);
      expect((await BookingModel.findById(booking._id))?.bookingDate).toEqual(at(15));
      expect(await CourtLockModel.countDocuments({ expiresAt: { $gt: new Date() } })).toBe(0);
    });

    it('rescheduleBooking falla con conflicto si el lock de la cancha está tomado', async () => {
      const booking = await book(at(15), at(16));
      await CourtLockModel.create({ courtId, owner: 'otro', expiresAt: new Date(Date.now() + 60000) });
      await expect(service.rescheduleBooking(tenantId, booking._id, at(17), at(18))).rejects.toBeInstanceOf(BookingConflictError);
    });

    it('reserva del administrador omite el saldo exigido por pagos en línea; la del estudiante no', async () => {
      jest.spyOn(TenantService.prototype, 'getTenantById').mockResolvedValue({
        isActive: true,
        config: {
          payments: {
            enableOnlinePayments: true,
            activeProvider: 'wompi',
            wompi: { pubKey: 'pk', integrityKey: 'ik', eventsKey: 'ek' },
          },
        },
      } as never);
      await expect(
        service.createBooking({ tenantId, studentId, courtId, startTime: at(14), endTime: at(15), serviceType: 'court_rental', price: 50 })
      ).rejects.toThrow('Saldo insuficiente');
      const booking = await service.createBooking({
        tenantId, studentId, courtId, startTime: at(14), endTime: at(15), serviceType: 'court_rental', price: 50, bookedByAdmin: true,
      });
      expect(booking.status).toBe('pending');
    });

    it('areCourtsAvailableBatch marca como no disponibles las franjas bloqueadas', async () => {
      const map = await service.areCourtsAvailableBatch(tenantId, [
        { courtId, startTime: at(11), endTime: at(12) },
        { courtId, startTime: at(13), endTime: at(14) },
      ]);
      expect(map.get(0)).toBe(false);
      expect(map.get(1)).toBe(true);
    });
  });
});
