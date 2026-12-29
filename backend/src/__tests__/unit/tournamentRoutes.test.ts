import { describe, it, expect, jest, beforeEach, afterEach } from '@jest/globals';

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
import { TournamentModel } from '../../infrastructure/database/models/TournamentModel';
import { GetTournamentUseCase } from '../../application/use-cases/GetTournamentUseCase';
import { GetGroupStageUseCase } from '../../application/use-cases/GetGroupStageUseCase';
import { MongoTournamentRepository } from '../../infrastructure/repositories/MongoTournamentRepository';
import { MongoBracketRepository } from '../../infrastructure/repositories/MongoBracketRepository';
import { UpdateTournamentUseCase } from '../../application/use-cases/UpdateTournamentUseCase';
import { GenerateBracketUseCase } from '../../application/use-cases/GenerateBracketUseCase';
import { RecordTournamentMatchResultUseCase } from '../../application/use-cases/RecordTournamentMatchResultUseCase';
import { GenerateGroupsUseCase } from '../../application/use-cases/GenerateGroupsUseCase';
import { MoveParticipantBetweenGroupsUseCase } from '../../application/use-cases/MoveParticipantBetweenGroupsUseCase';
import { SwapParticipantsBetweenGroupsUseCase } from '../../application/use-cases/SwapParticipantsBetweenGroupsUseCase';
import { LockGroupsAndGenerateFixturesUseCase } from '../../application/use-cases/LockGroupsAndGenerateFixturesUseCase';
import { RecordGroupMatchResultUseCase } from '../../application/use-cases/RecordGroupMatchResultUseCase';
import { AdvanceToKnockoutPhaseUseCase } from '../../application/use-cases/AdvanceToKnockoutPhaseUseCase';
import { DeleteBracketUseCase } from '../../application/use-cases/DeleteBracketUseCase';
import { DeleteGroupStageUseCase } from '../../application/use-cases/DeleteGroupStageUseCase';

const app = express();
app.use(express.json());
app.use('/tournaments', tournamentRoutes);

const CLUB = '507f1f77bcf86cd799439011';
const ID = '507f1f77bcf86cd799439013';

const mutations = [
  ['post', '/tournaments'],
  ['patch', `/tournaments/${ID}`],
  ['post', `/tournaments/${ID}/categories/c/generate-bracket`],
  ['post', `/tournaments/${ID}/matches/m/result`],
  ['post', `/tournaments/${ID}/categories/c/generate-groups`],
  ['put', `/tournaments/${ID}/categories/c/groups/move-participant`],
  ['put', `/tournaments/${ID}/categories/c/groups/swap-participants`],
  ['post', `/tournaments/${ID}/categories/c/groups/lock`],
  ['post', `/tournaments/${ID}/categories/c/groups/matches/m/result`],
  ['post', `/tournaments/${ID}/categories/c/advance-to-knockout`],
  ['delete', `/tournaments/${ID}/categories/c/bracket`],
  ['delete', `/tournaments/${ID}/categories/c/groups`],
] as const;

describe('tournament routes authorization', () => {
  beforeEach(() => {
    mockRole = 'student';
    mockValidate.mockResolvedValue({ hasAccess: true });
    jest.spyOn(TournamentModel, 'exists').mockResolvedValue({ _id: ID } as never);
    for (const UseCase of [
      UpdateTournamentUseCase,
      GenerateBracketUseCase,
      RecordTournamentMatchResultUseCase,
      GenerateGroupsUseCase,
      MoveParticipantBetweenGroupsUseCase,
      SwapParticipantsBetweenGroupsUseCase,
      LockGroupsAndGenerateFixturesUseCase,
      RecordGroupMatchResultUseCase,
      AdvanceToKnockoutPhaseUseCase,
      DeleteBracketUseCase,
      DeleteGroupStageUseCase,
    ]) {
      jest.spyOn(UseCase.prototype, 'execute').mockResolvedValue({} as never);
    }
  });

  afterEach(() => {
    jest.restoreAllMocks();
  });

  describe.each(['student', 'professor'])('%s cannot mutate tournaments', (role) => {
    it.each(mutations)('%s %s responds 403', async (verb, url) => {
      mockRole = role;

      const res = await request(app)[verb](url).set('X-Tenant-ID', CLUB).send({});

      expect(res.status).toBe(403);
    });
  });

  it.each(mutations)('tenant_admin is not blocked by role for %s %s', async (verb, url) => {
    mockRole = 'tenant_admin';

    const res = await request(app)[verb](url).set('X-Tenant-ID', CLUB).send({});

    expect(res.status).not.toBe(403);
  });

  it('returns 404 for a tournament of another club on GET /:id', async () => {
    mockRole = 'student';
    jest.spyOn(TournamentModel, 'exists').mockResolvedValue(null as never);

    const res = await request(app).get(`/tournaments/${ID}`).set('X-Tenant-ID', CLUB);

    expect(res.status).toBe(404);
  });

  it('lets a student read tournaments of their own club', async () => {
    mockRole = 'student';
    jest.spyOn(MongoTournamentRepository.prototype, 'findAllByTenant').mockResolvedValue([]);
    jest.spyOn(GetTournamentUseCase.prototype, 'execute').mockResolvedValue({ id: ID, name: 'Club' } as any);
    jest.spyOn(MongoBracketRepository.prototype, 'findByTournamentAndCategory').mockResolvedValue({ id: 'b1' } as any);
    jest.spyOn(GetGroupStageUseCase.prototype, 'execute').mockResolvedValue({ id: 'gs1' } as any);

    const listRes = await request(app).get('/tournaments').set('X-Tenant-ID', CLUB);
    const detailRes = await request(app).get(`/tournaments/${ID}`).set('X-Tenant-ID', CLUB);
    const bracketRes = await request(app).get(`/tournaments/${ID}/categories/c/bracket`).set('X-Tenant-ID', CLUB);
    const groupsRes = await request(app).get(`/tournaments/${ID}/categories/c/groups`).set('X-Tenant-ID', CLUB);

    expect(listRes.status).toBe(200);
    expect(detailRes.status).toBe(200);
    expect(bracketRes.status).toBe(200);
    expect(groupsRes.status).toBe(200);
  });
});

describe('GetTournamentUseCase tenant filter', () => {
  it('delegates to findByIdAndTenant', async () => {
    const repo = {
      findById: jest.fn(),
      findByIdAndTenant: jest.fn().mockResolvedValue(null),
    } as any;
    const useCase = new GetTournamentUseCase(repo);

    await useCase.execute(ID, 'other-club');

    expect(repo.findById).not.toHaveBeenCalled();
    expect(repo.findByIdAndTenant).toHaveBeenCalledWith(ID, 'other-club');
  });
});
