import { Types } from 'mongoose';
import { Match } from '../../domain/entities/Match';
import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { MatchModel, MatchDocument } from '../database/models/MatchModel';

export class MongoMatchRepository implements IMatchRepository {
    async save(match: Match): Promise<Match> {
        const doc = new MatchModel({
            ...match,
            tenantId: new Types.ObjectId(match.tenantId),
            winnerId: new Types.ObjectId(match.winnerId),
            loserId: new Types.ObjectId(match.loserId),
        });
        const saved = await doc.save();
        return this.mapToEntity(saved);
    }

    async findById(id: string): Promise<Match | null> {
        const doc = await MatchModel.findById(id).lean();
        return doc ? this.mapToEntity(doc as any) : null;
    }

    async findByTenant(tenantId: string, limit: number = 20): Promise<Match[]> {
        const docs = await MatchModel.find({ tenantId: new Types.ObjectId(tenantId) })
            .sort({ date: -1 })
            .limit(limit)
            .lean();
        return docs.map(doc => this.mapToEntity(doc as any));
    }

    async findByUser(userId: string, tenantId: string): Promise<Match[]> {
        const docs = await MatchModel.find({
            tenantId: new Types.ObjectId(tenantId),
            $or: [
                { winnerId: new Types.ObjectId(userId) },
                { loserId: new Types.ObjectId(userId) }
            ]
        })
            .sort({ date: -1 })
            .lean();
        return docs.map(doc => this.mapToEntity(doc as any));
    }

    async findOpenByParticipant(tenantId: string, userId: string): Promise<Match[]> {
        const user = new Types.ObjectId(userId);
        const docs = await MatchModel.find({
            tenantId: new Types.ObjectId(tenantId),
            status: 'pending',
            $or: [{ winnerId: user }, { loserId: user }]
        })
            .sort({ date: -1 })
            .lean();
        return docs.map(doc => this.mapToEntity(doc as any));
    }

    async findExpiredPendingByTenant(tenantId: string, now: Date): Promise<Match[]> {
        const docs = await MatchModel.find({
            tenantId: new Types.ObjectId(tenantId),
            status: 'pending',
            expiresAt: { $lte: now }
        })
            .sort({ date: 1 })
            .lean();
        return docs.map(doc => this.mapToEntity(doc as any));
    }

    async hasOpenBetween(tenantId: string, firstId: string, secondId: string): Promise<boolean> {
        const first = new Types.ObjectId(firstId);
        const second = new Types.ObjectId(secondId);
        const found = await MatchModel.exists({
            tenantId: new Types.ObjectId(tenantId),
            status: 'pending',
            $or: [
                { winnerId: first, loserId: second },
                { winnerId: second, loserId: first }
            ]
        });
        return found !== null;
    }

    async resolvePending(
        id: string,
        tenantId: string,
        rivalId: string,
        status: 'confirmed' | 'disputed'
    ): Promise<Match | null> {
        const rival = new Types.ObjectId(rivalId);
        const doc = await MatchModel.findOneAndUpdate(
            {
                _id: new Types.ObjectId(id),
                tenantId: new Types.ObjectId(tenantId),
                status: 'pending',
                reportedBy: { $ne: rival },
                $or: [{ winnerId: rival }, { loserId: rival }]
            },
            { $set: { status } },
            { new: true }
        ).lean();
        return doc ? this.mapToEntity(doc as any) : null;
    }

    async resolveExpiredPendingByAdmin(
        id: string,
        tenantId: string,
        status: 'confirmed' | 'disputed',
        now: Date
    ): Promise<Match | null> {
        const doc = await MatchModel.findOneAndUpdate(
            {
                _id: new Types.ObjectId(id),
                tenantId: new Types.ObjectId(tenantId),
                status: 'pending',
                expiresAt: { $lte: now }
            },
            { $set: { status } },
            { new: true }
        ).lean();
        return doc ? this.mapToEntity(doc as any) : null;
    }

    async reopen(id: string): Promise<void> {
        await MatchModel.updateOne({ _id: new Types.ObjectId(id) }, { $set: { status: 'pending' } });
    }

    async findDueForAdminNotice(now: Date, limit: number): Promise<Match[]> {
        const docs = await MatchModel.find({
            status: 'pending',
            expiresAt: { $lte: now },
            adminNotifiedAt: { $exists: false }
        })
            .sort({ expiresAt: 1 })
            .limit(limit)
            .lean();
        return docs.map(doc => this.mapToEntity(doc as any));
    }

    async claimAdminNotice(id: string, now: Date): Promise<boolean> {
        const doc = await MatchModel.findOneAndUpdate(
            {
                _id: new Types.ObjectId(id),
                status: 'pending',
                expiresAt: { $lte: now },
                adminNotifiedAt: { $exists: false }
            },
            { $set: { adminNotifiedAt: now } },
            { new: true }
        ).lean();
        return doc !== null;
    }

    private mapToEntity(doc: MatchDocument): Match {
        return {
            id: doc._id.toString(),
            tenantId: doc.tenantId.toString(),
            winnerId: doc.winnerId.toString(),
            loserId: doc.loserId.toString(),
            score: doc.score,
            date: doc.date,
            isTournament: doc.isTournament,
            isOffPeak: doc.isOffPeak,
            isMatchmakingChallenge: doc.isMatchmakingChallenge,
            metadata: doc.metadata,
            status: doc.status ?? 'confirmed',
            reportedBy: doc.reportedBy?.toString(),
            expiresAt: doc.expiresAt,
            adminNotifiedAt: doc.adminNotifiedAt
        };
    }
}
