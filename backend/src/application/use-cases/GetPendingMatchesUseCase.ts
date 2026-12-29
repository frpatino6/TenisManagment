import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { IClubPlayerRepository } from '../../domain/repositories/IClubPlayerRepository';

export interface PendingMatch {
    id: string;
    opponentName: string;
    iWon: boolean;
    score: string;
    canConfirm: boolean;
}

export class GetPendingMatchesUseCase {
    constructor(
        private readonly matchRepository: IMatchRepository,
        private readonly players: IClubPlayerRepository
    ) { }

    public async execute(tenantId: string, userId: string, role: string): Promise<PendingMatch[]> {
        if (role !== 'student') return [];

        const matches = await this.matchRepository.findOpenByParticipant(tenantId, userId);
        if (matches.length === 0) return [];

        const names = new Map(
            (await this.players.findActivePlayers(tenantId)).map(p => [p.userId, p.name])
        );

        return matches.map(match => {
            const iWon = match.winnerId === userId;
            return {
                id: match.id as string,
                opponentName: names.get(iWon ? match.loserId : match.winnerId) ?? 'Jugador',
                iWon,
                score: match.score,
                canConfirm: match.reportedBy !== userId
            };
        });
    }
}
