import { describe, it, expect, jest, beforeEach } from '@jest/globals';

let mockRole = 'student';

jest.mock('../../application/middleware/firebaseAuth', () => ({
  firebaseAuthMiddleware: (req: any, _res: unknown, next: () => void) => {
    req.user = { id: 'user-1', uid: 'uid-1', role: mockRole };
    next();
  },
}));

jest.mock('../../application/services/TenantService', () => ({
  TenantService: jest.fn().mockImplementation(() => ({
    validateTenantAccess: jest.fn(async () => ({ hasAccess: true })),
  })),
}));

import express from 'express';
import request from 'supertest';
import matchRoutes from '../../presentation/routes/match';
import { MongoMatchRepository } from '../../infrastructure/repositories/MongoMatchRepository';
import { MongoClubPlayerRepository } from '../../infrastructure/repositories/MongoClubPlayerRepository';
import { RankingService } from '../../application/services/RankingService';
import { Match } from '../../domain/entities/Match';

const app = express();
app.use(express.json());
app.use('/matches', matchRoutes);

const CLUB = '507f1f77bcf86cd799439011';
const MATCH_ID = '507f1f77bcf86cd799439013';
const HOUR = 60 * 60 * 1000;
let current: Match;

const pendingMatch = (overrides: Partial<Match> = {}): Match => ({
  id: MATCH_ID,
  tenantId: CLUB,
  winnerId: 'user-2',
  loserId: 'user-1',
  score: '6-2',
  date: new Date(Date.now() - 50 * HOUR),
  isTournament: false,
  isOffPeak: false,
  status: 'pending',
  reportedBy: 'user-2',
  expiresAt: new Date(Date.now() - 2 * HOUR),
  ...overrides,
});

describe('match routes confirmation flow', () => {
  beforeEach(() => {
    mockRole = 'student';
    current = pendingMatch();
    jest.spyOn(MongoClubPlayerRepository.prototype, 'findActivePlayers').mockResolvedValue([
      { userId: 'user-1', name: 'Ana' },
      { userId: 'user-2', name: 'Beto' },
    ]);
    jest.spyOn(MongoMatchRepository.prototype, 'findExpiredPendingByTenant')
      .mockImplementation(async () => [current]);
    jest.spyOn(MongoMatchRepository.prototype, 'findOpenByParticipant')
      .mockImplementation(async () => [current]);
    jest.spyOn(MongoMatchRepository.prototype, 'findById')
      .mockImplementation(async () => current);
    jest.spyOn(MongoMatchRepository.prototype, 'resolvePending')
      .mockImplementation(async (_id, _tenantId, _rivalId, status) => ({ ...current, status }));
    jest.spyOn(MongoMatchRepository.prototype, 'resolveExpiredPendingByAdmin')
      .mockImplementation(async (_id, _tenantId, status) => ({ ...current, status }));
    jest.spyOn(RankingService.prototype, 'processMatchResult').mockResolvedValue({} as never);
  });

  it('returns expired pending matches for the club admin', async () => {
    mockRole = 'tenant_admin';

    const res = await request(app).get('/matches/pending?scope=club').set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(200);
    expect(res.body).toEqual([expect.objectContaining({
      id: MATCH_ID,
      winnerName: 'Beto',
      loserName: 'Ana',
      score: '6-2',
      reportedByName: 'Beto',
      hoursWaiting: expect.any(Number),
    })]);
    expect(Number.isInteger(res.body[0].hoursWaiting)).toBe(true);
  });

  it('forbids a student from the club inbox', async () => {
    const res = await request(app).get('/matches/pending?scope=club').set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(403);
    expect(res.body).toEqual({ error: expect.any(String) });
  });

  it('returns an empty list for a professor without scope', async () => {
    mockRole = 'professor';

    const res = await request(app).get('/matches/pending').set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(200);
    expect(res.body).toEqual([]);
  });

  it('lets the rival confirm via HTTP', async () => {
    mockRole = 'student';

    const res = await request(app).post(`/matches/${MATCH_ID}/confirm`).set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(200);
    expect(res.body.match).toMatchObject({ status: 'confirmed' });
    expect(RankingService.prototype.processMatchResult).toHaveBeenCalledTimes(1);
  });

  it('lets the rival reject via HTTP and stores disputed', async () => {
    mockRole = 'student';

    const res = await request(app).post(`/matches/${MATCH_ID}/reject`).set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(200);
    expect(res.body.match).toMatchObject({ status: 'disputed' });
    expect(RankingService.prototype.processMatchResult).not.toHaveBeenCalled();
  });

  it('forbids a non admin from resolving a match they did not play', async () => {
    mockRole = 'professor';
    current = pendingMatch({ winnerId: 'a', loserId: 'b', reportedBy: 'a' });

    const res = await request(app).post(`/matches/${MATCH_ID}/confirm`).set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(403);
    expect(RankingService.prototype.processMatchResult).not.toHaveBeenCalled();
  });
});
