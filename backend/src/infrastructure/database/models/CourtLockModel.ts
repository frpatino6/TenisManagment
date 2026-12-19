import { Schema, model, Document, Types } from 'mongoose';

export interface CourtLockDocument extends Document {
  courtId: Types.ObjectId;
  owner: string;
  expiresAt: Date;
}

const CourtLockSchema = new Schema<CourtLockDocument>({
  courtId: { type: Schema.Types.ObjectId, required: true, unique: true },
  owner: { type: String, required: true },
  expiresAt: { type: Date, required: true }
});

CourtLockSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 60 });

export const CourtLockModel = model<CourtLockDocument>('CourtLock', CourtLockSchema);
