import { BalanceMovement } from '../entities/BalanceMovement';

export interface BalanceMovementQuery {
  tenantId: string;
  studentId?: string;
  page: number;
  limit: number;
}

export interface BalanceMovementPage {
  items: BalanceMovement[];
  total: number;
}

export interface BalanceMovementRepository {
  create(movement: Omit<BalanceMovement, 'id' | 'createdAt'>): Promise<BalanceMovement>;
  list(query: BalanceMovementQuery): Promise<BalanceMovementPage>;
  sumAdjustments(tenantId: string, studentId?: string): Promise<Map<string, number>>;
}
