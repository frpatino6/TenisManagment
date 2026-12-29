import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { ResolveMatchUseCase } from '../../application/use-cases/ResolveMatchUseCase';
import { GetPendingMatchesUseCase } from '../../application/use-cases/GetPendingMatchesUseCase';
import { GetClubPendingMatchesUseCase } from '../../application/use-cases/GetClubPendingMatchesUseCase';
import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { RankingService } from '../../application/services/RankingService';
import { Match } from '../../domain/entities/Match';
import { clubMonthStart } from '../../application/utils/clubMonth';

const HOUR = 60 * 60 * 1000;

const makeMatch = (overrides: Partial<Match> = {}): Match => ({
    id: 'm1',
    tenantId: 't1',
    winnerId: 'a',
    loserId: 'b',
    score: '6-0',
    date: new Date(Date.now() - 50 * HOUR),
    isTournament: false,
    isOffPeak: false,
    status: 'pending',
    reportedBy: 'a',
    expiresAt: new Date(Date.now() - 2 * HOUR),
    ...overrides
});

describe('match confirmation', () => {
    let matches: jest.Mocked<IMatchRepository>;
    let ranking: jest.Mocked<RankingService>;
    let useCase: ResolveMatchUseCase;
    let current: Match;

    beforeEach(() => {
        current = makeMatch();
        matches = {
            findById: jest.fn(async () => current),
            resolvePending: jest.fn(async (_id, _tenantId, _rivalId, status) => ({ ...current, status })),
            resolveExpiredPendingByAdmin: jest.fn(async (_id, _tenantId, status, now) =>
                current.expiresAt && current.expiresAt <= now ? { ...current, status } : null
            ),
            reopen: jest.fn(async () => undefined),
            findOpenByParticipant: jest.fn(async () => [current]),
            findExpiredPendingByTenant: jest.fn(async () => [current])
        } as any;
        ranking = { processMatchResult: jest.fn(async () => ({})) } as any;
        useCase = new ResolveMatchUseCase(matches, ranking);
    });

    it('lets the rival confirm a pending match even after the deadline', async () => {
        const result = await useCase.execute('m1', 't1', 'b', 'student', 'confirmed');

        expect(result.match.status).toBe('confirmed');
        expect(matches.resolvePending).toHaveBeenCalledWith('m1', 't1', 'b', 'confirmed');
        expect(ranking.processMatchResult).toHaveBeenCalledTimes(1);
    });

    it('stores disputed without touching the ranking when the rival rejects', async () => {
        const result = await useCase.execute('m1', 't1', 'b', 'student', 'disputed');

        expect(result.match.status).toBe('disputed');
        expect(result.rankingChanges).toBeNull();
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('does not let the reporter resolve their own report', async () => {
        await expect(useCase.execute('m1', 't1', 'a', 'student', 'confirmed')).rejects.toMatchObject({ status: 404 });
        expect(matches.resolvePending).not.toHaveBeenCalled();
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('does not let a non-participant without the club role resolve a match', async () => {
        await expect(
            useCase.execute('m1', 't1', 'external', 'professor', 'confirmed')
        ).rejects.toMatchObject({ status: 403 });
        expect(matches.resolvePending).not.toHaveBeenCalled();
        expect(matches.resolveExpiredPendingByAdmin).not.toHaveBeenCalled();
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('does not let a super_admin use the club path', async () => {
        await expect(
            useCase.execute('m1', 't1', 'external', 'super_admin', 'confirmed')
        ).rejects.toMatchObject({ status: 403 });
        expect(matches.resolveExpiredPendingByAdmin).not.toHaveBeenCalled();
    });

    it('lets the club admin confirm an expired pending match once', async () => {
        const result = await useCase.execute('m1', 't1', 'admin', 'tenant_admin', 'confirmed');

        expect(result.match.status).toBe('confirmed');
        expect(matches.resolveExpiredPendingByAdmin).toHaveBeenCalledWith(
            'm1', 't1', 'confirmed', expect.any(Date)
        );
        expect(matches.resolvePending).not.toHaveBeenCalled();
        expect(ranking.processMatchResult).toHaveBeenCalledTimes(1);
    });

    it('lets the club admin dispute an expired pending match without ranking', async () => {
        const result = await useCase.execute('m1', 't1', 'admin', 'tenant_admin', 'disputed');

        expect(result.match.status).toBe('disputed');
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('does not let the club admin resolve a match before the deadline', async () => {
        current = makeMatch({ expiresAt: new Date(Date.now() + 10 * HOUR) });

        await expect(
            useCase.execute('m1', 't1', 'admin', 'tenant_admin', 'confirmed')
        ).rejects.toMatchObject({ status: 404 });
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('returns 404 when there is nothing pending to resolve', async () => {
        current = makeMatch({ status: 'confirmed' });

        await expect(
            useCase.execute('m1', 't1', 'b', 'student', 'confirmed')
        ).rejects.toMatchObject({ status: 404 });
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('does not apply ranking twice on a second confirmation', async () => {
        await useCase.execute('m1', 't1', 'b', 'student', 'confirmed');
        current = makeMatch({ status: 'confirmed' });

        await expect(
            useCase.execute('m1', 't1', 'b', 'student', 'confirmed')
        ).rejects.toMatchObject({ status: 404 });
        expect(ranking.processMatchResult).toHaveBeenCalledTimes(1);
    });

    it('returns 404 when a concurrent confirmation already resolved the match', async () => {
        matches.resolvePending.mockResolvedValue(null);

        await expect(
            useCase.execute('m1', 't1', 'b', 'student', 'confirmed')
        ).rejects.toMatchObject({ status: 404 });
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('reopens the match if the ranking fails after the rival confirms', async () => {
        ranking.processMatchResult.mockRejectedValue(new Error('db'));

        await expect(
            useCase.execute('m1', 't1', 'b', 'student', 'confirmed')
        ).rejects.toThrow('db');
        expect(matches.reopen).toHaveBeenCalledWith('m1');
    });

    it('reopens the match if the ranking fails after the club admin confirms', async () => {
        ranking.processMatchResult.mockRejectedValue(new Error('db'));

        await expect(
            useCase.execute('m1', 't1', 'admin', 'tenant_admin', 'confirmed')
        ).rejects.toThrow('db');
        expect(matches.reopen).toHaveBeenCalledWith('m1');
    });

    it('lists pending matches from the point of view of a student, without cutting by deadline', async () => {
        const pending = new GetPendingMatchesUseCase(matches, {
            findActivePlayers: async () => [{ userId: 'a', name: 'Ana' }, { userId: 'b', name: 'Beto' }]
        });

        expect(await pending.execute('t1', 'b', 'student')).toEqual([
            { id: 'm1', opponentName: 'Ana', iWon: false, score: '6-0', canConfirm: true }
        ]);
        expect((await pending.execute('t1', 'a', 'student'))[0]).toMatchObject({ opponentName: 'Beto', canConfirm: false });
        expect(await pending.execute('t1', 'b', 'professor')).toEqual([]);
        expect(await pending.execute('t1', 'b', 'tenant_admin')).toEqual([]);
        expect(matches.findOpenByParticipant).toHaveBeenCalledWith('t1', 'b');
    });

    it('lists expired pending matches for a club admin', async () => {
        const now = new Date('2026-12-28T12:00:00.000Z');
        const reportedAt = new Date('2026-12-26T10:30:00.000Z');
        current = makeMatch({ date: reportedAt, reportedBy: 'a', expiresAt: new Date('2026-12-28T10:30:00.000Z') });
        const clubPending = new GetClubPendingMatchesUseCase(matches, {
            findActivePlayers: async () => [{ userId: 'a', name: 'Ana' }, { userId: 'b', name: 'Beto' }]
        });

        expect(await clubPending.execute('t1', 'tenant_admin', now)).toEqual([{
            id: 'm1',
            winnerName: 'Ana',
            loserName: 'Beto',
            score: '6-0',
            reportedByName: 'Ana',
            reportedAt: reportedAt.toISOString(),
            hoursWaiting: 49
        }]);
        expect(matches.findExpiredPendingByTenant).toHaveBeenCalledWith('t1', now);
    });

    it('falls back to Jugador for unknown names in the club inbox', async () => {
        const now = new Date('2026-12-28T12:00:00.000Z');
        current = makeMatch({
            date: new Date('2026-12-26T12:00:00.000Z'),
            reportedBy: 'staff',
            expiresAt: new Date('2026-12-28T12:00:00.000Z')
        });
        const clubPending = new GetClubPendingMatchesUseCase(matches, {
            findActivePlayers: async () => [{ userId: 'a', name: 'Ana' }]
        });

        expect(await clubPending.execute('t1', 'tenant_admin', now)).toEqual([
            expect.objectContaining({ winnerName: 'Ana', loserName: 'Jugador', reportedByName: 'Jugador', hoursWaiting: 48 })
        ]);
    });

    it.each(['student', 'professor', 'super_admin'])('forbids %s from the club pending inbox', async role => {
        const clubPending = new GetClubPendingMatchesUseCase(matches, {
            findActivePlayers: async () => []
        });

        await expect(clubPending.execute('t1', role)).rejects.toMatchObject({ status: 403 });
        expect(matches.findExpiredPendingByTenant).not.toHaveBeenCalled();
    });

    it('starts the month at Bogota midnight', () => {
        expect(clubMonthStart(new Date('2026-12-01T03:00:00Z')).toISOString()).toBe('2026-11-01T05:00:00.000Z');
        expect(clubMonthStart(new Date('2026-12-15T12:00:00Z')).toISOString()).toBe('2026-12-01T05:00:00.000Z');
    });
});
