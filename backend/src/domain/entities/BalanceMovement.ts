export type BalanceMovementType =
  | 'opening'
  | 'topup'
  | 'booking_charge'
  | 'refund'
  | 'adjustment'
  | 'manual_collection';

export type BalanceMovementMethod = 'cash' | 'card' | 'transfer' | 'wallet';

export interface BalanceMovement {
  id: string;
  tenantId: string;
  studentId: string;
  type: BalanceMovementType;
  amount: number;
  balanceBefore: number;
  balanceAfter: number;
  reason: string;
  method?: BalanceMovementMethod;
  note?: string;
  bookingId?: string;
  paymentId?: string;
  createdBy?: string;
  createdAt: Date;
}
