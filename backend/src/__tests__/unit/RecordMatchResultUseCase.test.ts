import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { RecordMatchResultUseCase, RecordMatchInput } from '../../application/use-cases/RecordMatchResultUseCase';
import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { IClubPlayerRepository } from '../../domain/repositories/IClubPlayerRepository';
import { RankingService } from '../../application/services/RankingService';

describe('RecordMatchResultUseCase', () => {
    let useCase: RecordMatchResultUseCase;
    let matches: jest.Mocked<IMatchRepository>;
    let ranking: jest.Mocked<RankingService>;

    const input: RecordMatchInput = {
        tenantId: 't1',
        reporterId: 'a',
        reporterRole: 'student',
        winnerId: 'a',
        loserId: 'b',
        score: '6-0',
        isTournament: true,
        isOffPeak: true
    };

    beforeEach(() => {
        matches = {
            save: jest.fn(async (match: any) => ({ ...match, id: 'm1' })),
            hasOpenBetween: jest.fn(async () => false)
        } as any;
        ranking = { processMatchResult: jest.fn(async () => ({})) } as any;
        const players: IClubPlayerRepository = {
            findActivePlayers: async () => [{ userId: 'a', name: 'A' }, { userId: 'b', name: 'B' }]
        };
        useCase = new RecordMatchResultUseCase(matches, ranking, players);
    });

    it('leaves a student report pending, without bonuses or ranking changes', async () => {
        const result = await useCase.execute(input);

        expect(result.match).toMatchObject({ status: 'pending', isTournament: false, isOffPeak: false, reportedBy: 'a' });
        expect(result.match.expiresAt!.getTime() - result.match.date.getTime()).toBe(48 * 60 * 60 * 1000);
        expect(result.rankingChanges).toBeNull();
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it('lets a student report a match they lost as pending', async () => {
        const result = await useCase.execute({ ...input, reporterId: 'b', winnerId: 'a', loserId: 'b' });

        expect(result.match).toMatchObject({ status: 'pending', reportedBy: 'b' });
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it.each(['professor', 'tenant_admin'])('applies a %s record at once with its bonuses', async role => {
        const result = await useCase.execute({ ...input, reporterId: 'staff', reporterRole: role });

        expect(result.match.status).toBe('confirmed');
        expect(result.match.expiresAt).toBeUndefined();
        expect(ranking.processMatchResult).toHaveBeenCalledWith({
            tenantId: 't1', winnerId: 'a', loserId: 'b', isTournament: true, isOffPeak: true
        });
    });

    it('rejects roles that are neither student nor staff', async () => {
        await expect(
            useCase.execute({ ...input, reporterId: 'staff', reporterRole: 'super_admin' })
        ).rejects.toMatchObject({ status: 403 });
        expect(matches.save).not.toHaveBeenCalled();
        expect(ranking.processMatchResult).not.toHaveBeenCalled();
    });

    it.each([
        [{ loserId: 'a' }, 400],
        [{ reporterId: 'c' }, 403],
        [{ loserId: 'outsider' }, 400]
    ])('rejects %j', async (change, status) => {
        await expect(useCase.execute({ ...input, ...change })).rejects.toMatchObject({ status });
        expect(matches.save).not.toHaveBeenCalled();
    });

    it('rejects a second pending report between the same players', async () => {
        matches.hasOpenBetween.mockResolvedValue(true);

        await expect(useCase.execute(input)).rejects.toMatchObject({ status: 409 });
        expect(matches.hasOpenBetween).toHaveBeenCalledWith('t1', 'a', 'b');
        expect(matches.save).not.toHaveBeenCalled();
    });
});
