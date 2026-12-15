import { describe, it, expect, jest, afterEach } from '@jest/globals';
import { Request, Response } from 'express';
import { Types } from 'mongoose';

jest.mock('../../application/middleware/firebaseAuth', () => ({
  firebaseAuthMiddleware: (req: any, _res: unknown, next: () => void) => {
    req.user = { id: req.headers['x-user'], uid: 'uid', role: 'student' };
    next();
  },
}));

import express from 'express';
import request from 'supertest';
import studentRoutes from '../../presentation/routes/studentDashboard';
import { mergeTenantConfig } from '../../application/services/TenantService';
import { ProfessorDashboardController } from '../../application/controllers/ProfessorDashboardController';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';

afterEach(() => jest.restoreAllMocks());

describe('join code rate limit', () => {
  const app = express();
  app.use(express.json());
  app.use('/student-dashboard', studentRoutes);

  const join = (user: string) =>
    request(app).post('/student-dashboard/tenants/join').set('x-user', user).send({});

  it('blocks only the user who keeps failing, not others on the same network', async () => {
    jest.spyOn(AuthUserModel, 'findOne').mockResolvedValue(null as never);
    for (let i = 0; i < 10; i++) await join('a');

    expect((await join('a')).status).toBe(429);
    expect((await join('b')).status).toBe(403);
  });
});

describe('mergeTenantConfig', () => {
  const current = {
    basePricing: 1,
    payments: { enableOnlinePayments: true, wompi: { pubKey: 'p', eventsKey: 'e' } },
  };

  it('keeps payment keys when the request does not send them', () => {
    expect(mergeTenantConfig<object>(current, { basePricing: 2 })).toEqual({
      ...current,
      basePricing: 2,
    });
  });

  it('keeps hidden keys when payments come without them', () => {
    const merged = mergeTenantConfig<typeof current>(current, {
      ...current,
      payments: { enableOnlinePayments: false, wompi: { pubKey: 'p2' } } as typeof current.payments,
    });

    expect(merged.payments.wompi).toEqual({ pubKey: 'p2', eventsKey: 'e' });
    expect(merged.payments.enableOnlinePayments).toBe(false);
  });
});

describe('professor student list balance', () => {
  it('adds only the balances of the requested club', async () => {
    const studentId = new Types.ObjectId();
    const tenantId = new Types.ObjectId();
    jest.spyOn(ProfessorModel, 'findOne').mockResolvedValue({ _id: new Types.ObjectId() } as never);
    jest.spyOn(ProfessorTenantModel, 'find').mockResolvedValue([] as never);
    jest
      .spyOn(ScheduleModel, 'find')
      .mockReturnValue({ distinct: jest.fn<() => Promise<never[]>>().mockResolvedValue([]) } as never);
    jest.spyOn(BookingModel, 'find').mockReturnValue({
      distinct: jest.fn<() => Promise<Types.ObjectId[]>>().mockResolvedValue([studentId]),
    } as never);
    jest
      .spyOn(StudentModel, 'find')
      .mockResolvedValue([{ _id: studentId, name: 'Ana', balance: -999 }] as never);
    const links = jest
      .spyOn(StudentTenantModel, 'find')
      .mockResolvedValue([{ studentId, balance: -10 }] as never);
    const json = jest.fn();

    await new ProfessorDashboardController().getStudents(
      { user: { id: 'auth' }, tenantId: tenantId.toString() } as unknown as Request,
      { json, status: jest.fn().mockReturnThis() } as unknown as Response,
    );

    expect(links).toHaveBeenCalledWith({
      studentId: { $in: [studentId] },
      tenantId: { $in: [tenantId] },
    });
    expect(json).toHaveBeenCalledWith({
      items: [expect.objectContaining({ balance: -10 })],
    });
  });
});
