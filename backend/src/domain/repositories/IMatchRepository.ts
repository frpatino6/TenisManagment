import { Match } from '../entities/Match';

export interface IMatchRepository {
    save(match: Match): Promise<Match>;
    findById(id: string): Promise<Match | null>;
    findByTenant(tenantId: string, limit?: number): Promise<Match[]>;
    findOpenByParticipant(tenantId: string, userId: string): Promise<Match[]>;
    findExpiredPendingByTenant(tenantId: string, now: Date): Promise<Match[]>;
    hasOpenBetween(tenantId: string, firstId: string, secondId: string): Promise<boolean>;
    resolvePending(
        id: string,
        tenantId: string,
        rivalId: string,
        status: 'confirmed' | 'disputed'
    ): Promise<Match | null>;
    resolveExpiredPendingByAdmin(
        id: string,
        tenantId: string,
        status: 'confirmed' | 'disputed',
        now: Date
    ): Promise<Match | null>;
    reopen(id: string): Promise<void>;
    findByUser(userId: string, tenantId: string): Promise<Match[]>;
    findDueForAdminNotice(now: Date, limit: number): Promise<Match[]>;
    claimAdminNotice(id: string, now: Date): Promise<boolean>;
}
