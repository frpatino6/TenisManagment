import { describe, it, expect, beforeAll, afterAll } from '@jest/globals';
import mongoose, { Types } from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { UserRankingModel } from '../../infrastructure/database/models/UserRankingModel';
import { MongoMatchRepository } from '../../infrastructure/repositories/MongoMatchRepository';
import { MongoUserRankingRepository } from '../../infrastructure/repositories/MongoUserRankingRepository';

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
            expiresAt: new Date(now.getTime() + 1000)
        });
        const resolve = (userId: Types.ObjectId) =>
            repository.resolvePending(saved.id!, tenantId, userId.toString(), 'confirmed', now);

        expect(await repository.hasOpenBetween(tenantId, rival.toString(), student.toString(), now)).toBe(true);
        expect(await resolve(student)).toBeNull();
        expect(await resolve(professor)).toBeNull();
        expect(await resolve(rival)).toMatchObject({ status: 'confirmed' });
        expect(await resolve(rival)).toBeNull();
        expect(await repository.findOpenByParticipant(tenantId, rival.toString(), now)).toEqual([]);
    });
});
