import { BalanceService } from '../application/services/BalanceService';
import { BalanceMovementRepository } from '../domain/repositories/BalanceMovementRepository';

const DUPLICATE_KEY_CODE = 11000;
const TOLERANCE = 0.01;

export type KeptValue = 'stored' | 'calculated';

export interface StoredBalance {
  tenantId: string;
  studentId: string;
  balance: number;
}

export interface BalanceRow {
  tenantId: string;
  studentId: string;
  stored: number;
  calculated: number;
  difference: number;
}

export interface BalanceOpeningDependencies {
  listStoredBalances(): Promise<StoredBalance[]>;
  balances: Pick<BalanceService, 'calculateBalance' | 'recordAdjustment' | 'syncBalance'>;
  movements: Pick<BalanceMovementRepository, 'create'>;
}

export interface BalanceOpeningOptions {
  apply: boolean;
  keep?: KeptValue;
}

export interface BalanceOpeningResult {
  rows: BalanceRow[];
  mismatches: BalanceRow[];
  adjustmentsCreated: number;
  openingsCreated: number;
  openingsAlreadyDone: number;
}

/**
 * Without `apply` nothing is written. With `apply`, mismatches are resolved according to `keep`
 * before each opening is created, so an interrupted run can be repeated safely.
 * Must not run concurrently with itself.
 */
export async function runBalanceOpening(
  { listStoredBalances, balances, movements }: BalanceOpeningDependencies,
  { apply, keep }: BalanceOpeningOptions,
): Promise<BalanceOpeningResult> {
  const rows: BalanceRow[] = [];
  for (const { tenantId, studentId, balance } of await listStoredBalances()) {
    const calculated = await balances.calculateBalance(studentId, tenantId);
    rows.push({ tenantId, studentId, stored: balance, calculated, difference: balance - calculated });
  }
  const isMismatch = (row: BalanceRow): boolean => Math.abs(row.difference) >= TOLERANCE;
  const result: BalanceOpeningResult = {
    rows,
    mismatches: rows.filter(isMismatch),
    adjustmentsCreated: 0,
    openingsCreated: 0,
    openingsAlreadyDone: 0,
  };

  if (!apply) return result;
  if (result.mismatches.length > 0 && !keep) {
    throw new Error(
      `${result.mismatches.length} mismatched balances: choose --keep=stored or --keep=calculated`,
    );
  }

  for (const row of rows) {
    const { tenantId, studentId, stored, calculated } = row;
    if (isMismatch(row)) {
      if (keep === 'stored') {
        await balances.recordAdjustment({
          tenantId,
          studentId,
          type: 'set',
          amount: stored,
          reason: 'Ajuste de apertura: se conserva el saldo guardado',
        });
        result.adjustmentsCreated += 1;
      } else {
        await balances.syncBalance(studentId, tenantId, calculated);
      }
    }

    const opening = isMismatch(row) && keep === 'calculated' ? calculated : stored;
    if (Math.abs(opening) < TOLERANCE) continue;
    try {
      await movements.create({
        tenantId,
        studentId,
        type: 'opening',
        amount: opening,
        balanceBefore: 0,
        balanceAfter: opening,
        reason: 'Saldo de apertura',
      });
      result.openingsCreated += 1;
    } catch (error) {
      if ((error as { code?: number }).code !== DUPLICATE_KEY_CODE) throw error;
      result.openingsAlreadyDone += 1;
    }
  }

  return result;
}
