import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { RankingService } from '../services/RankingService';
import { MatchError } from './MatchError';
import { RecordMatchResultResponse } from './RecordMatchResultUseCase';

export class ResolveMatchUseCase {
    constructor(
        private readonly matchRepository: IMatchRepository,
        private readonly rankingService: RankingService
    ) { }

    /**
     * Solo el rival de quien reportó puede resolver un resultado pendiente. El
     * cambio de estado es atómico para que no sume dos veces; si el ranking
     * falla, el resultado vuelve a quedar pendiente.
     */
    public async execute(
        matchId: string,
        tenantId: string,
        rivalId: string,
        decision: 'confirmed' | 'rejected'
    ): Promise<RecordMatchResultResponse> {
        const match = await this.matchRepository.resolvePending(matchId, tenantId, rivalId, decision, new Date());
        if (!match) {
            throw new MatchError('No hay un resultado pendiente que puedas resolver', 404);
        }
        if (decision === 'rejected') {
            return { match, rankingChanges: null };
        }

        try {
            const rankingChanges = await this.rankingService.processMatchResult({
                tenantId,
                winnerId: match.winnerId,
                loserId: match.loserId,
                isTournament: match.isTournament,
                isOffPeak: match.isOffPeak
            });
            return { match, rankingChanges };
        } catch (error) {
            await this.matchRepository.reopen(matchId);
            throw error;
        }
    }
}
