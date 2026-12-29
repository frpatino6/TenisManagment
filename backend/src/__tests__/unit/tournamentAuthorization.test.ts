import { describe, it, expect, jest } from '@jest/globals';
import { GenerateGroupsUseCase } from '../../application/use-cases/GenerateGroupsUseCase';
import { MoveParticipantBetweenGroupsUseCase } from '../../application/use-cases/MoveParticipantBetweenGroupsUseCase';
import { SwapParticipantsBetweenGroupsUseCase } from '../../application/use-cases/SwapParticipantsBetweenGroupsUseCase';
import { LockGroupsAndGenerateFixturesUseCase } from '../../application/use-cases/LockGroupsAndGenerateFixturesUseCase';
import { RecordGroupMatchResultUseCase } from '../../application/use-cases/RecordGroupMatchResultUseCase';
import { AdvanceToKnockoutPhaseUseCase } from '../../application/use-cases/AdvanceToKnockoutPhaseUseCase';
import { DeleteBracketUseCase } from '../../application/use-cases/DeleteBracketUseCase';
import { DeleteGroupStageUseCase } from '../../application/use-cases/DeleteGroupStageUseCase';
import { EnrollPlayerUseCase } from '../../application/use-cases/EnrollPlayerUseCase';
import { ITournamentRepository } from '../../domain/repositories/ITournamentRepository';
import { GroupStageRepository } from '../../domain/repositories/GroupStageRepository';
import { IBracketRepository } from '../../domain/repositories/IBracketRepository';
import { IUserRankingRepository } from '../../domain/repositories/IUserRankingRepository';

const tournamentId = 't-1';
const categoryId = 'cat-1';
const tenantId = 'tenant-1';
const tournament = { id: tournamentId, tenantId, categories: [] } as any;

function tournamentRepo(): jest.Mocked<ITournamentRepository> {
    return {
        create: jest.fn(),
        findById: jest.fn(),
        findByIdAndTenant: jest.fn(),
        findAllByTenant: jest.fn(),
        update: jest.fn(),
        delete: jest.fn(),
        addParticipantToCategory: jest.fn(),
        removeParticipantFromCategory: jest.fn(),
    } as any;
}

function groupStageRepo(): jest.Mocked<GroupStageRepository> {
    return {
        create: jest.fn(),
        findByTournamentAndCategory: jest.fn(),
        update: jest.fn(),
        delete: jest.fn(),
    } as any;
}

function bracketRepo(): jest.Mocked<IBracketRepository> {
    return {
        create: jest.fn(),
        findByTournamentAndCategory: jest.fn(),
        update: jest.fn(),
        delete: jest.fn(),
    } as any;
}

type MutatorFactory = (tRepo: jest.Mocked<ITournamentRepository>) => {
    run: (actorRole: string, actorTenantId: string) => Promise<unknown>;
    repoCalls: () => jest.Mock[];
};

const mutators: Array<[string, MutatorFactory]> = [
    ['GenerateGroupsUseCase', (tRepo) => {
        const gRepo = groupStageRepo();
        const rankingRepo = { findByUserAndTenant: jest.fn() } as unknown as IUserRankingRepository;
        const useCase = new GenerateGroupsUseCase(tRepo, gRepo, rankingRepo, {} as any);
        return {
            run: (actorRole, actorTenantId) => useCase.execute({
                tournamentId, categoryId, tenantId: actorTenantId, actorRole, config: undefined
            }),
            repoCalls: () => [tRepo.findById, gRepo.findByTournamentAndCategory],
        };
    }],
    ['MoveParticipantBetweenGroupsUseCase', (tRepo) => {
        const gRepo = groupStageRepo();
        const useCase = new MoveParticipantBetweenGroupsUseCase(gRepo, tRepo);
        return {
            run: (actorRole, actorTenantId) => useCase.execute({
                tournamentId, categoryId, tenantId: actorTenantId, actorRole,
                participantId: 'p1', fromGroupId: 'g1', toGroupId: 'g2'
            }),
            repoCalls: () => [tRepo.findById, gRepo.findByTournamentAndCategory],
        };
    }],
    ['SwapParticipantsBetweenGroupsUseCase', (tRepo) => {
        const gRepo = groupStageRepo();
        const useCase = new SwapParticipantsBetweenGroupsUseCase(gRepo, tRepo);
        return {
            run: (actorRole, actorTenantId) => useCase.execute({
                tournamentId, categoryId, tenantId: actorTenantId, actorRole,
                participant1Id: 'p1', group1Id: 'g1', participant2Id: 'p2', group2Id: 'g2'
            }),
            repoCalls: () => [tRepo.findById, gRepo.findByTournamentAndCategory],
        };
    }],
    ['LockGroupsAndGenerateFixturesUseCase', (tRepo) => {
        const gRepo = groupStageRepo();
        const useCase = new LockGroupsAndGenerateFixturesUseCase(gRepo, tRepo, {} as any);
        return {
            run: (actorRole, actorTenantId) => useCase.execute({
                tournamentId, categoryId, tenantId: actorTenantId, actorRole
            }),
            repoCalls: () => [tRepo.findById, gRepo.findByTournamentAndCategory],
        };
    }],
    ['RecordGroupMatchResultUseCase', (tRepo) => {
        const gRepo = groupStageRepo();
        const useCase = new RecordGroupMatchResultUseCase(gRepo, tRepo, {} as any);
        return {
            run: (actorRole, actorTenantId) => useCase.execute({
                tournamentId, categoryId, tenantId: actorTenantId, actorRole,
                matchId: 'm1', winnerId: 'p1', score: '6-0'
            }),
            repoCalls: () => [tRepo.findById, gRepo.findByTournamentAndCategory],
        };
    }],
    ['AdvanceToKnockoutPhaseUseCase', (tRepo) => {
        const gRepo = groupStageRepo();
        const bRepo = bracketRepo();
        const useCase = new AdvanceToKnockoutPhaseUseCase(gRepo, tRepo, bRepo, {} as any);
        return {
            run: (actorRole, actorTenantId) => useCase.execute({
                tournamentId, categoryId, tenantId: actorTenantId, actorRole
            }),
            repoCalls: () => [tRepo.findById, gRepo.findByTournamentAndCategory],
        };
    }],
    ['DeleteBracketUseCase', (tRepo) => {
        const bRepo = bracketRepo();
        const useCase = new DeleteBracketUseCase(tRepo, bRepo);
        return {
            run: (actorRole, actorTenantId) => useCase.execute(
                tournamentId, categoryId, { tenantId: actorTenantId, role: actorRole }
            ),
            repoCalls: () => [tRepo.findById, bRepo.findByTournamentAndCategory],
        };
    }],
    ['DeleteGroupStageUseCase', (tRepo) => {
        const gRepo = groupStageRepo();
        const useCase = new DeleteGroupStageUseCase(tRepo, gRepo);
        return {
            run: (actorRole, actorTenantId) => useCase.execute(
                tournamentId, categoryId, { tenantId: actorTenantId, role: actorRole }
            ),
            repoCalls: () => [tRepo.findById, gRepo.findByTournamentAndCategory],
        };
    }],
];

describe.each(mutators)('%s authorization', (_name, factory) => {
    it.each(['student', 'professor'])('rejects role %s with 403', async (role) => {
        const tRepo = tournamentRepo();
        const mutator = factory(tRepo);

        await expect(mutator.run(role, tenantId)).rejects.toMatchObject({ status: 403 });
        mutator.repoCalls().forEach(call => expect(call).not.toHaveBeenCalled());
    });

    it('returns 404 when the tournament belongs to another club', async () => {
        const tRepo = tournamentRepo();
        tRepo.findById.mockResolvedValue(tournament);
        const mutator = factory(tRepo);

        await expect(mutator.run('tenant_admin', 'other-tenant')).rejects.toMatchObject({ status: 404 });
    });
});

describe('EnrollPlayerUseCase tenant check', () => {
    it('returns 404 when tournament belongs to another club', async () => {
        const tRepo = tournamentRepo();
        const bRepo = bracketRepo();
        tRepo.findById.mockResolvedValue(tournament);
        const useCase = new EnrollPlayerUseCase(tRepo, bRepo);

        await expect(useCase.execute(tournamentId, categoryId, 'p1', 'other-tenant'))
            .rejects.toMatchObject({ status: 404 });
    });

    it('allows a non-admin member of the club to enroll', async () => {
        const tRepo = tournamentRepo();
        const bRepo = bracketRepo();
        const draftTournament = {
            ...tournament,
            status: 'DRAFT',
            categories: [{ id: categoryId, participants: [] }],
        };
        tRepo.findById.mockResolvedValue(draftTournament);
        bRepo.findByTournamentAndCategory.mockResolvedValue(null);
        tRepo.addParticipantToCategory.mockResolvedValue(draftTournament);
        const useCase = new EnrollPlayerUseCase(tRepo, bRepo);

        await expect(useCase.execute(tournamentId, categoryId, 'p1', tenantId)).resolves.toBeUndefined();
        expect(tRepo.addParticipantToCategory).toHaveBeenCalledWith(tournamentId, categoryId, 'p1');
    });
});
