import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { ResolveMatchUseCase } from '../../application/use-cases/ResolveMatchUseCase';
import { GetPendingMatchesUseCase } from '../../application/use-cases/GetPendingMatchesUseCase';
import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { RankingService } from '../../application/services/RankingService';
import { Match } from '../../domain/entities/Match';
import { clubMonthStart } from '../../application/utils/clubMonth';

const match: Match = {
    id: 'm1', tenantId: 't1', winnerId: 'a', loserId: 'b', score: '6-0',
    date: new Date(), isTournament: false, isOffPeak: false, reportedBy: 'a'
};

describe('match confirmation', () => {
    let matches: jest.Mocked<IMatchRepository>;
    let ranking: jest.Mocked<RankingService>;
    let useCase: ResolveMatchUseCase;

    beforeEach(() => {
        matches = {
            resolvePending: jest.fn(async () => match),
            reopen: jest.fn(async () => undefined),
            findOpenByParticipant: jest.fn(async () => [match])
        } as any;
        ranking = { processMatchResult: jest.fn(async () => ({})) } as any;
        useCase = new ResolveMatchUseCase(matches, ranking);
    });

    it('applies the ranking when the rival confirms', async () => {
        await useCase.execute('m1', 't1', 'b', 'confirmed');

        expect(ranking.processMatchResult).toHaveBeenCalledTimes(1);
    });

    it('does not touch the ranking when rejected', async () => {
        const result = await useCase.execute('m1', 't1', 'b', 'rejected');

        expect(result.rankingChanges).toBeNull();
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('fails when there is nothing the user can resolve', async () => {
        matches.resolvePending.mockResolvedValue(null);

        await expect(useCase.execute('m1', 't1', 'a', 'confirmed')).rejects.toMatchObject({ status: 404 });
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('reopens the match if the ranking fails', async () => {
        ranking.processMatchResult.mockRejectedValue(new Error('db'));

        await expect(useCase.execute('m1', 't1', 'b', 'confirmed')).rejects.toThrow('db');
        expect(matches.reopen).toHaveBeenCalledWith('m1');
    });

    it('lists pending matches from the point of view of the user', async () => {
        const pending = new GetPendingMatchesUseCase(matches, {
            findActivePlayers: async () => [{ userId: 'a', name: 'Ana' }, { userId: 'b', name: 'Beto' }]
        });

        expect(await pending.execute('t1', 'b')).toEqual([
            { id: 'm1', opponentName: 'Ana', iWon: false, score: '6-0', canConfirm: true }
        ]);
        expect((await pending.execute('t1', 'a'))[0]).toMatchObject({ opponentName: 'Beto', canConfirm: false });
    });

    it('starts the month at Bogota midnight', () => {
        expect(clubMonthStart(new Date('2026-12-01T03:00:00Z')).toISOString()).toBe('2026-11-01T05:00:00.000Z');
        expect(clubMonthStart(new Date('2026-12-15T12:00:00Z')).toISOString()).toBe('2026-12-01T05:00:00.000Z');
    });
});
