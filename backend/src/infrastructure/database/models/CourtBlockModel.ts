import { Schema, model, Document, Types } from 'mongoose';

export interface CourtBlockDocument extends Document {
  tenantId: Types.ObjectId;
  courtId: Types.ObjectId;
  startTime: Date;
  endTime: Date;
  reason?: string;
  createdBy: Types.ObjectId;
  createdAt: Date;
  updatedAt: Date;
}

const CourtBlockSchema = new Schema<CourtBlockDocument>(
  {
    tenantId: { type: Schema.Types.ObjectId, ref: 'Tenant', required: true },
    courtId: { type: Schema.Types.ObjectId, ref: 'Court', required: true },
    startTime: { type: Date, required: true },
    endTime: { type: Date, required: true },
    reason: { type: String, trim: true, maxlength: 500 },
    createdBy: { type: Schema.Types.ObjectId, ref: 'AuthUser', required: true },
  },
  { timestamps: true }
);

CourtBlockSchema.index({ tenantId: 1, courtId: 1, startTime: 1, endTime: 1 });

export const CourtBlockModel = model<CourtBlockDocument>('CourtBlock', CourtBlockSchema);
