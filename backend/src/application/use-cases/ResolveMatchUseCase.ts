import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { RankingService } from '../services/RankingService';
import { Match } from '../../domain/entities/Match';
import { MatchError } from './MatchError';
import { RecordMatchResultResponse } from './RecordMatchResultUseCase';

export type MatchDecision = 'confirmed' | 'disputed';

export class ResolveMatchUseCase {
    constructor(
        private readonly matchRepository: IMatchRepository,
        private readonly rankingService: RankingService
    ) { }

    /**
     * El rival de quien reportó puede resolver mientras el resultado siga
     * pendiente, aunque haya vencido el plazo. El administrador del club solo
     * puede resolver pendientes vencidos de su club. El cambio de estado es
     * atómico para que no sume dos veces; si el ranking falla, el resultado
     * vuelve a quedar pendiente.
     */
    public async execute(
        matchId: string,
        tenantId: string,
        actorId: string,
        actorRole: string,
        decision: MatchDecision
    ): Promise<RecordMatchResultResponse> {
        const current = await this.matchRepository.findById(matchId);
        if (!current || current.tenantId !== tenantId || current.status !== 'pending') {
            throw new MatchError('No hay un resultado pendiente que puedas resolver', 404);
        }

        const isParticipant = current.winnerId === actorId || current.loserId === actorId;
        const isRival = isParticipant && current.reportedBy !== actorId;

        let match: Match | null;
        if (isRival) {
            match = await this.matchRepository.resolvePending(matchId, tenantId, actorId, decision);
        } else if (isParticipant) {
            throw new MatchError('No hay un resultado pendiente que puedas resolver', 404);
        } else if (actorRole !== 'tenant_admin') {
            throw new MatchError('No tienes permiso para resolver este partido', 403);
        } else {
            match = await this.matchRepository.resolveExpiredPendingByAdmin(matchId, tenantId, decision, new Date());
        }

        if (!match) {
            throw new MatchError('No hay un resultado pendiente que puedas resolver', 404);
        }
        if (decision === 'disputed') {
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
