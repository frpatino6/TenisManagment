import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { IClubPlayerRepository } from '../../domain/repositories/IClubPlayerRepository';
import { MatchError } from './MatchError';

export interface ClubPendingMatch {
    id: string;
    winnerName: string;
    loserName: string;
    score: string;
    reportedByName: string;
    reportedAt: string;
    hoursWaiting: number;
}

export class GetClubPendingMatchesUseCase {
    constructor(
        private readonly matchRepository: IMatchRepository,
        private readonly players: IClubPlayerRepository
    ) { }

    public async execute(tenantId: string, role: string, now: Date = new Date()): Promise<ClubPendingMatch[]> {
        if (role !== 'tenant_admin') {
            throw new MatchError('Solo el administrador del club puede ver los partidos vencidos', 403);
        }

        const matches = await this.matchRepository.findExpiredPendingByTenant(tenantId, now);
        if (matches.length === 0) return [];

        const names = new Map(
            (await this.players.findActivePlayers(tenantId)).map(p => [p.userId, p.name])
        );

        return matches.map(match => {
            const reportedAt = match.date;
            return {
                id: match.id as string,
                winnerName: names.get(match.winnerId) ?? 'Jugador',
                loserName: names.get(match.loserId) ?? 'Jugador',
                score: match.score,
                reportedByName: (match.reportedBy ? names.get(match.reportedBy) : undefined) ?? 'Jugador',
                reportedAt: reportedAt.toISOString(),
                hoursWaiting: Math.floor((now.getTime() - reportedAt.getTime()) / (60 * 60 * 1000))
            };
        });
    }
}
