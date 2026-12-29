import { describe, it, expect, beforeAll, afterAll } from '@jest/globals';
import mongoose, { Types } from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { UserRankingModel } from '../../infrastructure/database/models/UserRankingModel';
import { MatchModel } from '../../infrastructure/database/models/MatchModel';
import { MongoMatchRepository } from '../../infrastructure/repositories/MongoMatchRepository';
import { MongoUserRankingRepository } from '../../infrastructure/repositories/MongoUserRankingRepository';

const HOUR = 60 * 60 * 1000;

describe('ranking repositories', () => {
    let server: MongoMemoryServer;
    const tenantId = new Types.ObjectId().toString();
    const student = new Types.ObjectId();
    const rival = new Types.ObjectId();
    const professor = new Types.ObjectId();

    beforeAll(async () => {
        server = await MongoMemoryServer.create();
        await mongoose.connect(server.getUri());
    }, 60000);

    afterAll(async () => {
        await mongoose.disconnect();
        await server.stop();
    });

    it('lists only club students and resets only last month race points', async () => {
        const doc = await StudentModel.create({
            authUserId: student, name: 'Ana', email: 'ana@tennis.test', membershipType: 'basic'
        });
        await StudentTenantModel.create({ studentId: doc._id, tenantId });
        await UserRankingModel.create([
            { tenantId, userId: student, monthlyRacePoints: 40, lastResetDate: new Date('2026-11-10') },
            { tenantId, userId: professor, eloScore: 1500 }
        ]);
        const repository = new MongoUserRankingRepository();

        await repository.resetMonthlyRace(new Date('2026-12-01'), tenantId);
        const rows = await repository.getRankingsWithUsers(tenantId, 'elo', 50);

        expect(rows).toEqual([expect.objectContaining({ userName: 'Ana', position: 1, monthlyRacePoints: 0 })]);
    });

    it('lets only the rival resolve a pending match, once', async () => {
        const repository = new MongoMatchRepository();
        const now = new Date();
        const saved = await repository.save({
            tenantId,
            winnerId: student.toString(),
            loserId: rival.toString(),
            score: '6-0',
            date: now,
            isTournament: false,
            isOffPeak: false,
            status: 'pending',
            reportedBy: student.toString(),
            expiresAt: new Date(now.getTime() + 48 * HOUR)
        });
        const resolve = (userId: Types.ObjectId) =>
            repository.resolvePending(saved.id!, tenantId, userId.toString(), 'confirmed');

        expect(await repository.hasOpenBetween(tenantId, rival.toString(), student.toString())).toBe(true);
        expect(await resolve(student)).toBeNull();
        expect(await resolve(professor)).toBeNull();
        expect(await resolve(rival)).toMatchObject({ status: 'confirmed' });
        expect(await resolve(rival)).toBeNull();
        expect(await repository.findOpenByParticipant(tenantId, rival.toString())).toEqual([]);
    });

    it('lets the rival resolve after expiration while the match is still pending', async () => {
        const repository = new MongoMatchRepository();
        const localTenant = new Types.ObjectId().toString();
        const a = new Types.ObjectId();
        const b = new Types.ObjectId();
        const now = new Date();
        const saved = await repository.save({
            tenantId: localTenant,
            winnerId: a.toString(),
            loserId: b.toString(),
            score: '6-2',
            date: new Date(now.getTime() - 49 * HOUR),
            isTournament: false,
            isOffPeak: false,
            status: 'pending',
            reportedBy: a.toString(),
            expiresAt: new Date(now.getTime() - HOUR)
        });

        expect(await repository.hasOpenBetween(localTenant, a.toString(), b.toString())).toBe(true);
        expect(await repository.findOpenByParticipant(localTenant, b.toString())).toHaveLength(1);
        expect(await repository.resolvePending(saved.id!, localTenant, a.toString(), 'confirmed')).toBeNull();
        expect(await repository.resolvePending(saved.id!, localTenant, b.toString(), 'disputed'))
            .toMatchObject({ status: 'disputed' });
        expect(await repository.resolvePending(saved.id!, localTenant, b.toString(), 'confirmed')).toBeNull();
        expect(await repository.hasOpenBetween(localTenant, a.toString(), b.toString())).toBe(false);
    });

    it('lets the club admin resolve only expired pending matches', async () => {
        const repository = new MongoMatchRepository();
        const localTenant = new Types.ObjectId().toString();
        const a = new Types.ObjectId();
        const b = new Types.ObjectId();
        const now = new Date();

        const fresh = await repository.save({
            tenantId: localTenant,
            winnerId: a.toString(),
            loserId: b.toString(),
            score: '6-1',
            date: now,
            isTournament: false,
            isOffPeak: false,
            status: 'pending',
            reportedBy: a.toString(),
            expiresAt: new Date(now.getTime() + 24 * HOUR)
        });
        expect(await repository.resolveExpiredPendingByAdmin(fresh.id!, localTenant, 'confirmed', now)).toBeNull();
        expect(await repository.findExpiredPendingByTenant(localTenant, now)).toEqual([]);
        expect(await repository.resolvePending(fresh.id!, localTenant, b.toString(), 'confirmed'))
            .toMatchObject({ status: 'confirmed' });

        const expired = await repository.save({
            tenantId: localTenant,
            winnerId: a.toString(),
            loserId: b.toString(),
            score: '7-5',
            date: new Date(now.getTime() - 50 * HOUR),
            isTournament: false,
            isOffPeak: false,
            status: 'pending',
            reportedBy: a.toString(),
            expiresAt: new Date(now.getTime() - 2 * HOUR)
        });
        const expiredList = await repository.findExpiredPendingByTenant(localTenant, now);
        expect(expiredList).toHaveLength(1);
        expect(expiredList[0]).toMatchObject({ id: expired.id, status: 'pending' });
        expect(await repository.resolveExpiredPendingByAdmin(expired.id!, localTenant, 'confirmed', now))
            .toMatchObject({ status: 'confirmed' });
        expect(await repository.resolveExpiredPendingByAdmin(expired.id!, localTenant, 'disputed', now)).toBeNull();
        expect(await repository.findExpiredPendingByTenant(localTenant, now)).toEqual([]);
    });

    it('lets only one of rival and club admin win after expiration', async () => {
        const repository = new MongoMatchRepository();
        const localTenant = new Types.ObjectId().toString();
        const a = new Types.ObjectId();
        const b = new Types.ObjectId();
        const now = new Date();
        const saved = await repository.save({
            tenantId: localTenant,
            winnerId: a.toString(),
            loserId: b.toString(),
            score: '6-3',
            date: new Date(now.getTime() - 50 * HOUR),
            isTournament: false,
            isOffPeak: false,
            status: 'pending',
            reportedBy: a.toString(),
            expiresAt: new Date(now.getTime() - HOUR)
        });

        const results = await Promise.all([
            repository.resolvePending(saved.id!, localTenant, b.toString(), 'confirmed'),
            repository.resolveExpiredPendingByAdmin(saved.id!, localTenant, 'disputed', now)
        ]);

        expect(results.filter(Boolean)).toHaveLength(1);
    });

    it('lists expired pending matches due for admin notice and claims each once', async () => {
        const repository = new MongoMatchRepository();
        const localTenant = new Types.ObjectId().toString();
        const a = new Types.ObjectId();
        const b = new Types.ObjectId();
        const now = new Date();

        const base = {
            tenantId: localTenant,
            winnerId: a.toString(),
            loserId: b.toString(),
            isTournament: false,
            isOffPeak: false,
            status: 'pending' as const,
            reportedBy: a.toString(),
        };
        const older = await repository.save({
            ...base,
            score: '6-0',
            date: new Date(now.getTime() - 52 * HOUR),
            expiresAt: new Date(now.getTime() - 4 * HOUR)
        });
        const newer = await repository.save({
            ...base,
            score: '6-1',
            date: new Date(now.getTime() - 50 * HOUR),
            expiresAt: new Date(now.getTime() - HOUR)
        });
        const fresh = await repository.save({
            ...base,
            score: '6-2',
            date: now,
            expiresAt: new Date(now.getTime() + 24 * HOUR)
        });
        const confirmed = await repository.save({
            ...base,
            status: 'confirmed',
            score: '6-3',
            date: new Date(now.getTime() - 52 * HOUR),
            expiresAt: new Date(now.getTime() - 4 * HOUR)
        });

        const due = await repository.findDueForAdminNotice(now, 1);
        expect(due.map(m => m.id)).toEqual([older.id]);
        expect(due[0]).toMatchObject({ status: 'pending', adminNotifiedAt: undefined });

        const allDue = await repository.findDueForAdminNotice(now, 10);
        expect(allDue.map(m => m.id)).toEqual([older.id, newer.id]);

        expect(await repository.claimAdminNotice(fresh.id!, now)).toBe(false);
        expect(await repository.claimAdminNotice(confirmed.id!, now)).toBe(false);

        const claims = await Promise.all([
            repository.claimAdminNotice(older.id!, now),
            repository.claimAdminNotice(older.id!, now)
        ]);
        expect(claims.filter(Boolean)).toHaveLength(1);

        const remaining = await repository.findDueForAdminNotice(now, 10);
        expect(remaining.map(m => m.id)).toEqual([newer.id]);
        expect(await repository.findById(older.id!)).toMatchObject({
            adminNotifiedAt: now
        });
    });

    it('treats legacy matches without status as confirmed', async () => {
        const id = new Types.ObjectId();
        await MatchModel.collection.insertOne({
            _id: id,
            tenantId: new Types.ObjectId(),
            winnerId: new Types.ObjectId(),
            loserId: new Types.ObjectId(),
            score: '6-4',
            date: new Date(),
            isTournament: false,
            isOffPeak: false,
            isMatchmakingChallenge: false
        });

        const match = await new MongoMatchRepository().findById(id.toString());

        expect(match).toMatchObject({ id: id.toString(), status: 'confirmed' });
    });
});
