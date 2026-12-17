import { Schema, model, Types } from 'mongoose';

export interface PaymentDocument {
  _id: Types.ObjectId;
  tenantId: Types.ObjectId; // Reference to Tenant (required for multi-tenancy)
  studentId: Types.ObjectId;
  professorId?: Types.ObjectId;
  bookingId?: Types.ObjectId;
  refundedBookingId?: Types.ObjectId; // Booking whose cancellation turned this payment into balance credit
  amount: number;
  date: Date;
  status: 'pending' | 'paid' | 'cancelled';
  method: 'cash' | 'card' | 'transfer' | 'wallet';
  concept?: string; // Keep for backwards compatibility
  description?: string; // New field for payment description
  externalReference?: string; // Reference from payment gateway (Wompi TRX ID)
  isOnline: boolean; // True if it's an online payment
  collectedBy?: string;
  note?: string;
  createdAt: Date;
  updatedAt: Date;
}

const PaymentSchema = new Schema<PaymentDocument>(
  {
    tenantId: {
      type: Schema.Types.ObjectId,
      ref: 'Tenant',
      required: true,
      index: true,
    },
    studentId: { type: Schema.Types.ObjectId, ref: 'Student', required: true, index: true },
    professorId: { type: Schema.Types.ObjectId, ref: 'Professor', index: true },
    bookingId: { type: Schema.Types.ObjectId, ref: 'Booking' },
    refundedBookingId: { type: Schema.Types.ObjectId, ref: 'Booking' },
    amount: { type: Number, required: true },
    date: { type: Date, required: true, index: true },
    status: { type: String, enum: ['pending', 'paid', 'cancelled'], default: 'paid' },
    method: { type: String, enum: ['cash', 'card', 'transfer', 'wallet'], required: true },
    concept: { type: String },
    description: { type: String },
    externalReference: { type: String, index: true, sparse: true },
    isOnline: { type: Boolean, default: false },
    collectedBy: { type: String },
    note: { type: String },
  },
  { timestamps: true },
);

// Compound indexes for multi-tenancy
PaymentSchema.index({ tenantId: 1, studentId: 1 });
PaymentSchema.index({ tenantId: 1, professorId: 1 });
PaymentSchema.index({ tenantId: 1, date: 1 });

export const PaymentModel = model<PaymentDocument>('Payment', PaymentSchema);
