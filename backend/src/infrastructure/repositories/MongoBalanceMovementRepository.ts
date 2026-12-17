import { Types } from 'mongoose';
import { BalanceMovement } from '../../domain/entities/BalanceMovement';
import {
  BalanceMovementPage,
  BalanceMovementQuery,
  BalanceMovementRepository,
} from '../../domain/repositories/BalanceMovementRepository';
import {
  BalanceMovementDocument,
  BalanceMovementModel,
} from '../database/models/BalanceMovementModel';

export class MongoBalanceMovementRepository implements BalanceMovementRepository {
  async create(movement: Omit<BalanceMovement, 'id' | 'createdAt'>): Promise<BalanceMovement> {
    const created = await BalanceMovementModel.create({
      tenantId: new Types.ObjectId(movement.tenantId),
      studentId: new Types.ObjectId(movement.studentId),
      type: movement.type,
      amount: movement.amount,
      balanceBefore: movement.balanceBefore,
      balanceAfter: movement.balanceAfter,
      reason: movement.reason,
      method: movement.method,
      note: movement.note,
      bookingId: movement.bookingId ? new Types.ObjectId(movement.bookingId) : undefined,
      paymentId: movement.paymentId ? new Types.ObjectId(movement.paymentId) : undefined,
      createdBy: movement.createdBy,
    });
    return this.toEntity(created);
  }

  async list({ tenantId, studentId, page, limit }: BalanceMovementQuery): Promise<BalanceMovementPage> {
    const filter = {
      tenantId: new Types.ObjectId(tenantId),
      ...(studentId !== undefined && { studentId: new Types.ObjectId(studentId) }),
    };
    const [docs, total] = await Promise.all([
      BalanceMovementModel.find(filter)
        .sort({ createdAt: -1, _id: -1 })
        .skip((page - 1) * limit)
        .limit(limit)
        .lean<BalanceMovementDocument[]>(),
      BalanceMovementModel.countDocuments(filter),
    ]);
    return { items: docs.map((doc) => this.toEntity(doc)), total };
  }

  async sumAdjustments(tenantId: string, studentId?: string): Promise<Map<string, number>> {
    const totals = await BalanceMovementModel.aggregate<{ _id: Types.ObjectId; total: number }>([
      {
        $match: {
          tenantId: new Types.ObjectId(tenantId),
          type: 'adjustment',
          ...(studentId !== undefined && { studentId: new Types.ObjectId(studentId) }),
        },
      },
      { $group: { _id: '$studentId', total: { $sum: '$amount' } } },
    ]);
    return new Map(totals.map(({ _id, total }) => [_id.toString(), total]));
  }

  private toEntity(doc: BalanceMovementDocument): BalanceMovement {
    return {
      id: doc._id.toString(),
      tenantId: doc.tenantId.toString(),
      studentId: doc.studentId.toString(),
      type: doc.type,
      amount: doc.amount,
      balanceBefore: doc.balanceBefore,
      balanceAfter: doc.balanceAfter,
      reason: doc.reason,
      method: doc.method,
      note: doc.note,
      bookingId: doc.bookingId?.toString(),
      paymentId: doc.paymentId?.toString(),
      createdBy: doc.createdBy,
      createdAt: doc.createdAt,
    };
  }
}
