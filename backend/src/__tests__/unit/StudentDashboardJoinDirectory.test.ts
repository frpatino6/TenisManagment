import { describe, it, beforeEach, afterEach, expect, jest } from '@jest/globals';
import { Request, Response } from 'express';
import { StudentDashboardController } from '../../application/controllers/StudentDashboardController';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { TenantMembershipLimitError } from '../../application/services/TenantMembershipLimitError';
import studentDashboardRouter from '../../presentation/routes/studentDashboard';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';

const join = jest.fn();

jest.mock('../../application/middleware/firebaseAuth', () => ({ firebaseAuthMiddleware: jest.fn() }));
jest.mock('../../application/middleware/tenant', () => ({
  extractTenantId: jest.fn(),
  requireTenantAccessIfPresent: jest.fn(() => jest.fn()),
  requireActiveTenant: jest.fn(() => jest.fn()),
}));
jest.mock('../../application/services/TenantService', () => ({
  TenantService: jest.fn().mockImplementation(() => ({ joinStudentToDirectoryTenant: (...args: unknown[]) => join(...args) })),
}));
jest.mock('../../application/services/BookingService', () => ({ BookingService: jest.fn() }));
jest.mock('../../application/services/BalanceService', () => ({ BalanceService: jest.fn() }));
jest.mock('../../infrastructure/database/models/AuthUserModel', () => ({ AuthUserModel: { findOne: jest.fn() } }));
jest.mock('../../infrastructure/database/models/StudentModel', () => ({ StudentModel: { findOne: jest.fn() } }));

const VALID_ID = 'a'.repeat(24);

describe('StudentDashboardController - joinTenantFromDirectory', () => {
  let controller: StudentDashboardController;
  let res: { status: jest.Mock; json: jest.Mock };

  const call = async (tenantId: string): Promise<void> => {
    const req = { params: { tenantId }, user: { id: 'u1' } } as unknown as Request;
    await controller.joinTenantFromDirectory(req, res as unknown as Response);
  };

  beforeEach(() => {
    join.mockReset();
    controller = new StudentDashboardController();
    res = { status: jest.fn(), json: jest.fn() };
    res.status.mockReturnValue(res);
    (AuthUserModel.findOne as jest.Mock).mockResolvedValue({ _id: 'au1' } as never);
    (StudentModel.findOne as jest.Mock).mockResolvedValue({ _id: { toString: () => 's1' } } as never);
  });

  afterEach(() => {
    jest.restoreAllMocks();
  });

  it('responde 201 la primera vez', async () => {
    join.mockResolvedValue({ id: VALID_ID, name: 'Club', created: true } as never);
    await call(VALID_ID);
    expect(join).toHaveBeenCalledWith('s1', VALID_ID);
    expect(res.status).toHaveBeenCalledWith(201);
    expect(res.json).toHaveBeenCalledWith({ success: true, data: { tenantId: VALID_ID, name: 'Club' } });
  });

  it('responde 200 si ya era miembro', async () => {
    join.mockResolvedValue({ id: VALID_ID, name: 'Club', created: false } as never);
    await call(VALID_ID);
    expect(res.status).toHaveBeenCalledWith(200);
  });

  it('responde 404 si el club no es elegible', async () => {
    join.mockResolvedValue(null as never);
    await call(VALID_ID);
    expect(res.status).toHaveBeenCalledWith(404);
  });

  it('responde 400 con id inválido sin unir', async () => {
    await call('abc');
    expect(res.status).toHaveBeenCalledWith(400);
    expect(join).not.toHaveBeenCalled();
  });

  it('responde 403 sin perfil de alumno', async () => {
    (StudentModel.findOne as jest.Mock).mockResolvedValue(null as never);
    await call(VALID_ID);
    expect(res.status).toHaveBeenCalledWith(403);
    expect(join).not.toHaveBeenCalled();
  });

  it('responde 500 ante error inesperado', async () => {
    jest.spyOn(console, 'error').mockImplementation(() => undefined);
    join.mockRejectedValue(new Error('boom') as never);
    await call(VALID_ID);
    expect(res.status).toHaveBeenCalledWith(500);
  });

  it('responde 409 si alcanzó el tope de clubes', async () => {
    join.mockRejectedValue(new TenantMembershipLimitError() as never);
    await call(VALID_ID);
    expect(res.status).toHaveBeenCalledWith(409);
    expect(res.json).toHaveBeenCalledWith({ success: false, message: new TenantMembershipLimitError().message });
  });
});

describe('studentDashboard routes - rol', () => {
  type Layer = { route?: { path: string; methods: Record<string, boolean>; stack: { handle: (...args: unknown[]) => unknown }[] } };
  const layers = (studentDashboardRouter as unknown as { stack: Layer[] }).stack;

  const roleGuard = (method: string, path: string): ((...args: unknown[]) => unknown) => {
    const layer = layers.find((l) => l.route?.path === path && l.route.methods[method]);
    return (layer as Required<Layer>).route.stack[0].handle;
  };

  it.each([
    ['get', '/tenants/directory'],
    ['post', '/tenants/:tenantId/join'],
  ])('%s %s rechaza profesor y admin con 403 y permite alumno', (method, path) => {
    const guard = roleGuard(method, path);
    for (const role of ['professor', 'admin']) {
      const r = { status: jest.fn(), json: jest.fn() };
      r.status.mockReturnValue(r);
      const next = jest.fn();
      guard({ user: { role } }, r, next);
      expect(r.status).toHaveBeenCalledWith(403);
      expect(next).not.toHaveBeenCalled();
    }
    const next = jest.fn();
    guard({ user: { role: 'student' } }, {}, next);
    expect(next).toHaveBeenCalled();
  });
});
