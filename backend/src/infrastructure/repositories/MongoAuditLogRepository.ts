import { Types } from 'mongoose';
import { AuditLog } from '../../domain/entities/AuditLog';
import { AuditLogPage, AuditLogRepository } from '../../domain/repositories/AuditLogRepository';
import { AuditLogDocument, AuditLogModel } from '../database/models/AuditLogModel';

const toEntity = (doc: AuditLogDocument): AuditLog => ({
  id: doc._id.toString(),
  actorId: doc.actorId.toString(),
  action: doc.action,
  targetType: doc.targetType,
  targetId: doc.targetId.toString(),
  meta: doc.meta ?? {},
  createdAt: doc.createdAt,
});

export class MongoAuditLogRepository implements AuditLogRepository {
  async create(entry: Omit<AuditLog, 'id' | 'createdAt'>): Promise<AuditLog> {
    const created = await AuditLogModel.create({
      actorId: new Types.ObjectId(entry.actorId),
      action: entry.action,
      targetType: entry.targetType,
      targetId: new Types.ObjectId(entry.targetId),
      meta: entry.meta,
    });
    return toEntity(created);
  }

  async list(page: number, limit: number): Promise<AuditLogPage> {
    const [docs, total] = await Promise.all([
      AuditLogModel.find({})
        .sort({ createdAt: -1, _id: -1 })
        .skip((page - 1) * limit)
        .limit(limit),
      AuditLogModel.countDocuments({}),
    ]);
    return { items: docs.map(toEntity), total };
  }
}
