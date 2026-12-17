import { Schema, model, Types } from 'mongoose';
import {
  BalanceMovementMethod,
  BalanceMovementType,
} from '../../../domain/entities/BalanceMovement';

export interface BalanceMovementDocument {
  _id: Types.ObjectId;
  tenantId: Types.ObjectId;
  studentId: Types.ObjectId;
  type: BalanceMovementType;
  amount: number;
  balanceBefore: number;
  balanceAfter: number;
  reason: string;
  method?: BalanceMovementMethod;
  note?: string;
  bookingId?: Types.ObjectId;
  paymentId?: Types.ObjectId;
  createdBy?: string;
  createdAt: Date;
}

const BalanceMovementSchema = new Schema<BalanceMovementDocument>(
  {
    tenantId: { type: Schema.Types.ObjectId, ref: 'Tenant', required: true },
    studentId: { type: Schema.Types.ObjectId, ref: 'Student', required: true },
    type: {
      type: String,
      enum: ['opening', 'topup', 'booking_charge', 'refund', 'adjustment', 'manual_collection'],
      required: true,
    },
    amount: { type: Number, required: true },
    balanceBefore: { type: Number, required: true },
    balanceAfter: { type: Number, required: true },
    reason: { type: String, required: true },
    method: { type: String, enum: ['cash', 'card', 'transfer', 'wallet'] },
    note: { type: String },
    bookingId: { type: Schema.Types.ObjectId, ref: 'Booking' },
    paymentId: { type: Schema.Types.ObjectId, ref: 'Payment' },
    createdBy: { type: String },
  },
  { timestamps: { createdAt: true, updatedAt: false } },
);

BalanceMovementSchema.index({ tenantId: 1, studentId: 1, createdAt: -1 });
BalanceMovementSchema.index({ tenantId: 1, createdAt: -1 });
BalanceMovementSchema.index(
  { bookingId: 1 },
  { unique: true, partialFilterExpression: { type: 'refund', bookingId: { $exists: true } } },
);
BalanceMovementSchema.index(
  { tenantId: 1, studentId: 1 },
  { unique: true, partialFilterExpression: { type: 'opening' } },
);

export const BalanceMovementModel = model<BalanceMovementDocument>(
  'BalanceMovement',
  BalanceMovementSchema,
);
