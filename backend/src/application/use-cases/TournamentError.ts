export class TournamentError extends Error {
    constructor(message: string, public readonly status: 400 | 403 | 404 | 409) {
        super(message);
        this.name = 'TournamentError';
    }
}

export interface TournamentActor {
    tenantId: string;
    role: string;
}

export function assertTournamentAdmin(role: string | undefined): void {
    if (role !== 'tenant_admin') {
        throw new TournamentError('Solo el administrador del club puede modificar torneos', 403);
    }
}

export function assertTournamentInTenant<T extends { tenantId: string }>(
    tournament: T | null | undefined,
    tenantId: string | undefined
): asserts tournament is T {
    if (!tournament || !tenantId || tournament.tenantId !== tenantId) {
        throw new TournamentError('Torneo no encontrado', 404);
    }
}
