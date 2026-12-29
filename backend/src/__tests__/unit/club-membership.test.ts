import { describe, it, expect, jest, beforeEach } from '@jest/globals';

const mockValidate = jest.fn<(...args: unknown[]) => Promise<{ hasAccess: boolean }>>();
let mockRole = 'student';

jest.mock('../../application/middleware/firebaseAuth', () => ({
  firebaseAuthMiddleware: (req: any, _res: unknown, next: () => void) => {
    req.user = { id: 'user-1', uid: 'uid-1', role: mockRole };
    next();
  },
}));

jest.mock('../../application/services/TenantService', () => ({
  TenantService: jest.fn().mockImplementation(() => ({ validateTenantAccess: mockValidate })),
}));

import express from 'express';
import request from 'supertest';
import tournamentRoutes from '../../presentation/routes/tournament';
import matchRoutes from '../../presentation/routes/match';
import rankingRoutes from '../../presentation/routes/ranking';
import paymentRoutes from '../../presentation/routes/payment';
import professorRoutes from '../../presentation/routes/professorDashboard';
import studentRoutes from '../../presentation/routes/studentDashboard';
import { TournamentModel } from '../../infrastructure/database/models/TournamentModel';
import { hideSecrets } from '../../presentation/jsonReplacer';
import apiRouter from '../../presentation/routes/index';

const app = express();
app.use(express.json());
app.use('/tournaments', tournamentRoutes);
app.use('/matches', matchRoutes);
app.use('/ranking', rankingRoutes);
app.use('/payments', paymentRoutes);
app.use('/professor-dashboard', professorRoutes);
app.use('/student-dashboard', studentRoutes);

const CLUB = '507f1f77bcf86cd799439011';
const OTHER = '507f1f77bcf86cd799439012';
const ID = '507f1f77bcf86cd799439013';

describe('club membership per route', () => {
  beforeEach(() => {
    mockRole = 'student';
    mockValidate.mockResolvedValue({ hasAccess: false });
  });

  it.each([
    ['get', '/tournaments'],
    ['get', `/tournaments/${ID}`],
    ['post', `/tournaments/${ID}/categories/c/enroll`],
    ['post', '/matches'],
    ['get', '/ranking/elo'],
    ['get', '/ranking/race'],
    ['post', '/payments/init'],
    ['get', '/payments/transaction-status'],
    ['get', '/professor-dashboard/me'],
    ['get', '/professor-dashboard/students'],
    ['put', '/professor-dashboard/profile'],
    ['get', '/student-dashboard/me'],
    ['post', '/student-dashboard/book-court'],
    ['get', `/student-dashboard/tenants/${OTHER}/schedules`],
  ] as const)('%s %s responds 403 to an outsider', async (verb, url) => {
    const res = await request(app)[verb](url).set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(403);
  });

  it('checks the club from the URL, not the header', async () => {
    await request(app).get(`/student-dashboard/tenants/${OTHER}/schedules`).set('X-Tenant-ID', CLUB);

    expect(mockValidate).toHaveBeenLastCalledWith('user-1', 'student', OTHER, { allowInactive: true });
  });

  it.each([
    ['post', '/tournaments'],
    ['patch', `/tournaments/${ID}`],
    ['post', `/tournaments/${ID}/matches/m/result`],
    ['post', `/tournaments/${ID}/categories/c/generate-bracket`],
    ['post', `/tournaments/${ID}/categories/c/generate-groups`],
    ['delete', `/tournaments/${ID}/categories/c/bracket`],
    ['delete', `/tournaments/${ID}/categories/c/groups`],
  ] as const)('%s %s responds 403 to a non admin member', async (verb, url) => {
    mockValidate.mockResolvedValue({ hasAccess: true });
    const res = await request(app)[verb](url).set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(403);
  });

  it('rejects a tournament of another club even for the admin', async () => {
    mockRole = 'tenant_admin';
    mockValidate.mockResolvedValue({ hasAccess: true });
    jest.spyOn(TournamentModel, 'exists').mockResolvedValue(null as never);

    const res = await request(app).patch(`/tournaments/${ID}`).set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(404);
  });

  it('never serializes payment secrets', () => {
    const json = JSON.stringify(
      { config: { payments: { wompi: { pubKey: 'p', eventsKey: 'e', integrityKey: 'i' } } } },
      hideSecrets,
    );

    expect(json).toBe('{"config":{"payments":{"wompi":{"pubKey":"p"}}}}');
  });
});

describe('legacy routes', () => {
  const api = express();
  api.use('/api', apiRouter);

  it.each([
    ['delete', '/api/professor/schedule/1'],
    ['post', '/api/student/book-lesson'],
  ] as const)('%s %s no longer exists', async (verb, url) => {
    const res = await request(api)[verb](url);

    expect(res.status).toBe(404);
  });
});
