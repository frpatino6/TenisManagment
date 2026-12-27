export interface ClubPlayer {
    userId: string;
    name: string;
}

export interface IClubPlayerRepository {
    findActivePlayers(tenantId: string): Promise<ClubPlayer[]>;
}
