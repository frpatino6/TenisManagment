import { Schema, model, Document, Types } from 'mongoose';
import { AuditAction, AuditTargetType } from '../../../domain/entities/AuditLog';

export interface AuditLogDocument extends Document {
  _id: Types.ObjectId;
  actorId: Types.ObjectId;
  action: AuditAction;
  targetType: AuditTargetType;
  targetId: Types.ObjectId;
  meta: Record<string, unknown>;
  createdAt: Date;
}

const AuditLogSchema = new Schema<AuditLogDocument>(
  {
    actorId: { type: Schema.Types.ObjectId, required: true },
    action: {
      type: String,
      enum: ['tenant.activated', 'tenant.deactivated', 'tenant.payment_settings_updated'],
      required: true,
    },
    targetType: { type: String, enum: ['tenant'], required: true },
    targetId: { type: Schema.Types.ObjectId, required: true, index: true },
    meta: { type: Schema.Types.Mixed, default: {} },
  },
  { timestamps: { createdAt: true, updatedAt: false } },
);

AuditLogSchema.index({ createdAt: -1 });

export const AuditLogModel = model<AuditLogDocument>('AuditLog', AuditLogSchema);
