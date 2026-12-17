/** Spec 005, tarea 3b: apertura del historial de saldo. */
import { describe, expect, it, jest } from '@jest/globals';
import { BalanceOpeningDependencies, runBalanceOpening } from '../../scripts/balanceOpening';

const setup = (stored: number, calculated: number) => {
  const calculateBalance = jest.fn().mockResolvedValue(calculated);
  const recordAdjustment = jest.fn().mockResolvedValue({});
  const syncBalance = jest.fn().mockResolvedValue(calculated);
  const create = jest.fn().mockResolvedValue({});
  const deps: BalanceOpeningDependencies = {
    listStoredBalances: async () => [{ tenantId: 't1', studentId: 's1', balance: stored }],
    balances: { calculateBalance, recordAdjustment, syncBalance },
    movements: { create },
  };
  return { deps, recordAdjustment, syncBalance, create };
};

describe('runBalanceOpening', () => {
  it('reports mismatches without writing', async () => {
    const { deps, recordAdjustment, syncBalance, create } = setup(100, 70);

    const result = await runBalanceOpening(deps, { apply: false });

    expect(result.mismatches).toEqual([
      { tenantId: 't1', studentId: 's1', stored: 100, calculated: 70, difference: 30 },
    ]);
    expect(recordAdjustment).not.toHaveBeenCalled();
    expect(syncBalance).not.toHaveBeenCalled();
    expect(create).not.toHaveBeenCalled();
  });

  it('refuses to apply mismatches without an explicit choice', async () => {
    const { deps, recordAdjustment, create } = setup(100, 70);

    await expect(runBalanceOpening(deps, { apply: true })).rejects.toThrow('--keep');
    expect(recordAdjustment).not.toHaveBeenCalled();
    expect(create).not.toHaveBeenCalled();
  });

  it('adjusts to the stored value and opens with it', async () => {
    const { deps, recordAdjustment, create } = setup(100, 70);

    await runBalanceOpening(deps, { apply: true, keep: 'stored' });

    expect(recordAdjustment).toHaveBeenCalledWith(
      expect.objectContaining({ type: 'set', amount: 100 }),
    );
    expect(create).toHaveBeenCalledWith(
      expect.objectContaining({ type: 'opening', amount: 100, balanceAfter: 100 }),
    );
  });

  it('keeps the calculated value without adjustment', async () => {
    const { deps, recordAdjustment, syncBalance, create } = setup(100, 70);

    await runBalanceOpening(deps, { apply: true, keep: 'calculated' });

    expect(recordAdjustment).not.toHaveBeenCalled();
    expect(syncBalance).toHaveBeenCalledWith('s1', 't1', 70);
    expect(create).toHaveBeenCalledWith(expect.objectContaining({ amount: 70 }));
  });

  it('skips the opening for a zero balance', async () => {
    const { deps, create } = setup(0, 0);

    await runBalanceOpening(deps, { apply: true });

    expect(create).not.toHaveBeenCalled();
  });

  it('treats a duplicate opening as already done', async () => {
    const { deps, create } = setup(50, 50);
    create.mockRejectedValue({ code: 11000 });

    const result = await runBalanceOpening(deps, { apply: true });

    expect(result).toMatchObject({ openingsCreated: 0, openingsAlreadyDone: 1 });
  });

  it('propagates other errors', async () => {
    const { deps, create } = setup(50, 50);
    create.mockRejectedValue(new Error('db down'));

    await expect(runBalanceOpening(deps, { apply: true })).rejects.toThrow('db down');
  });
});
