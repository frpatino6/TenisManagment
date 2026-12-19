/**
 * Spec 011: autenticación Firebase + rol super_admin en las rutas /admin
 */

import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import express from 'express';
import request from 'supertest';

const mockVerifyIdToken = jest.fn<(token: string) => Promise<{ uid: string; email: string }>>();
const mockFindOne = jest.fn<(query: unknown) => Promise<unknown>>();

jest.mock('../../infrastructure/auth/firebase', () => ({
  __esModule: true,
  default: { auth: () => ({ verifyIdToken: (t: string) => mockVerifyIdToken(t) }) },
}));

jest.mock('../../infrastructure/config', () => ({
  config: { firebase: { enabled: true } },
}));

jest.mock('../../infrastructure/database/models/AuthUserModel', () => ({
  AuthUserModel: { findOne: (q: unknown) => mockFindOne(q) },
}));
jest.mock('../../infrastructure/database/models/StudentModel', () => ({ StudentModel: { findOne: jest.fn(async () => ({})) } }));
jest.mock('../../infrastructure/database/models/ProfessorModel', () => ({ ProfessorModel: { findOne: jest.fn(async () => ({})) } }));

jest.mock('../../infrastructure/services/Logger', () => ({
  Logger: jest.fn().mockImplementation(() => ({ warn: jest.fn(), info: jest.fn(), error: jest.fn() })),
}));

jest.mock('../../application/services/TenantService', () => ({
  TenantService: jest.fn().mockImplementation(() => ({})),
}));

jest.mock('../../infrastructure/di/ownerPanelFactory', () => ({
  createOwnerPanelUseCases: () => ({ recordAudit: { execute: jest.fn() } }),
}));

jest.mock('../../application/controllers/SuperAdminController', () => ({
  SuperAdminController: jest.fn().mockImplementation(() => {
    const ok = (_req: express.Request, res: express.Response) => res.json({ success: true });
    return {
      listTenants: ok,
      resendAdminInvite: ok,
      getTenant: ok,
      createTenant: ok,
      updateTenant: ok,
      deactivateTenant: ok,
      activateTenant: ok,
      getGlobalMetrics: ok,
    };
  }),
}));

jest.mock('../../application/controllers/OwnerPanelController', () => ({
  OwnerPanelController: jest.fn().mockImplementation(() => {
    const ok = (_req: express.Request, res: express.Response) => res.json({ success: true });
    return { listLeads: ok, updateLeadStatus: ok, listAudit: ok };
  }),
}));

import adminRouter from '../../presentation/routes/admin';

const buildApp = () => {
  const app = express();
  app.use(express.json());
  app.use('/api/admin', adminRouter);
  return app;
};

describe('Rutas /api/admin - autenticación', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockVerifyIdToken.mockResolvedValue({ uid: 'uid-1', email: 'o@x.com' });
  });

  it('responde 401 sin token', async () => {
    const res = await request(buildApp()).get('/api/admin/metrics');
    expect(res.status).toBe(401);
  });

  it('responde 401 con token Firebase inválido', async () => {
    mockVerifyIdToken.mockRejectedValue(new Error('bad token'));
    const res = await request(buildApp()).get('/api/admin/audit').set('Authorization', 'Bearer x');
    expect(res.status).toBe(401);
  });

  it('responde 403 si el usuario no es super_admin', async () => {
    mockFindOne.mockResolvedValue({ _id: 'u1', role: 'professor' });
    const res = await request(buildApp()).get('/api/admin/leads').set('Authorization', 'Bearer ok');
    expect(res.status).toBe(403);
  });

  it('permite el acceso a un super_admin', async () => {
    mockFindOne.mockResolvedValue({ _id: 'u1', role: 'super_admin' });
    const res = await request(buildApp()).get('/api/admin/metrics').set('Authorization', 'Bearer ok');
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ success: true });
  });
});
