import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { IClubPlayerRepository } from '../../domain/repositories/IClubPlayerRepository';
import { RankingService } from '../services/RankingService';
import { Match } from '../../domain/entities/Match';
import { MatchProcessResponse } from './ProcessMatchResultUseCase';
import { MatchError } from './MatchError';
import { Logger } from '../../infrastructure/services/Logger';

export const MATCH_CONFIRMATION_HOURS = 48;

export interface RecordMatchInput {
    tenantId: string;
    reporterId: string;
    reporterRole: string;
    winnerId: string;
    loserId: string;
    score: string;
    isTournament: boolean;
    isOffPeak: boolean;
}

export interface RecordMatchResultResponse {
    match: Match;
    rankingChanges: MatchProcessResponse | null;
}

export class RecordMatchResultUseCase {
    private readonly logger = new Logger({ service: 'RecordMatchResultUseCase' });

    constructor(
        private readonly matchRepository: IMatchRepository,
        private readonly rankingService: RankingService,
        private readonly players: IClubPlayerRepository
    ) { }

    /**
     * Lo que reporta un alumno queda pendiente de que el rival lo confirme y sin
     * bonos; lo que registra el profesor o el administrador cuenta al instante.
     */
    public async execute(input: RecordMatchInput): Promise<RecordMatchResultResponse> {
        const { tenantId, reporterId, reporterRole, winnerId, loserId, score } = input;
        const isStudent = reporterRole === 'student';
        const isStaff = reporterRole === 'tenant_admin' || reporterRole === 'professor';

        if (winnerId === loserId) {
            throw new MatchError('El ganador y el perdedor deben ser distintos', 400);
        }
        if (isStudent && reporterId !== winnerId && reporterId !== loserId) {
            throw new MatchError('Solo puedes reportar partidos que hayas jugado', 403);
        }
        if (!isStudent && !isStaff) {
            throw new MatchError('No tienes permiso para registrar resultados', 403);
        }

        const clubPlayers = new Set((await this.players.findActivePlayers(tenantId)).map(p => p.userId));
        if (!clubPlayers.has(winnerId) || !clubPlayers.has(loserId)) {
            throw new MatchError('Ambos jugadores deben ser alumnos activos del club', 400);
        }

        const now = new Date();
        if (isStudent && await this.matchRepository.hasOpenBetween(tenantId, winnerId, loserId)) {
            throw new MatchError('Ya hay un resultado pendiente entre estos jugadores', 409);
        }

        const isTournament = !isStudent && input.isTournament;
        const isOffPeak = !isStudent && input.isOffPeak;

        const match = await this.matchRepository.save({
            tenantId,
            winnerId,
            loserId,
            score,
            isTournament,
            isOffPeak,
            date: now,
            reportedBy: reporterId,
            status: isStudent ? 'pending' : 'confirmed',
            expiresAt: isStudent
                ? new Date(now.getTime() + MATCH_CONFIRMATION_HOURS * 60 * 60 * 1000)
                : undefined
        });

        this.logger.info('Resultado de partido registrado', { tenantId, winnerId, loserId, status: match.status });

        if (isStudent) {
            return { match, rankingChanges: null };
        }

        const rankingChanges = await this.rankingService.processMatchResult({
            tenantId,
            winnerId,
            loserId,
            isTournament,
            isOffPeak
        });

        return { match, rankingChanges };
    }
}
