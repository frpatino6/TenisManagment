import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import {
  NotifyExpiredMatchesDependencies,
  NotifyExpiredMatchesUseCase,
} from '../../application/use-cases/NotifyExpiredMatchesUseCase';
import { Match } from '../../domain/entities/Match';
import { NotificationPort } from '../../domain/services/NotificationPort';

const NOW = new Date('2026-12-20T10:00:00.000Z');
const HOUR_MS = 60 * 60 * 1000;
const BATCH_LIMIT = 100;

const buildMatch = (overrides: Partial<Match> = {}): Match => ({
  id: 'match-1',
  tenantId: 'tenant-1',
  winnerId: 'winner-1',
  loserId: 'loser-1',
  score: '6-2, 6-4',
  date: new Date(NOW.getTime() - 50 * HOUR_MS),
  isTournament: false,
  isOffPeak: false,
  status: 'pending',
  reportedBy: 'winner-1',
  expiresAt: new Date(NOW.getTime() - 2 * HOUR_MS),
  ...overrides,
});

const buildDeps = () => {
  const deps = {
    matches: {
      findDueForAdminNotice: jest.fn<NotifyExpiredMatchesDependencies['matches']['findDueForAdminNotice']>(),
      claimAdminNotice: jest.fn<NotifyExpiredMatchesDependencies['matches']['claimAdminNotice']>(),
    },
    notifications: {
      sendMatchPendingExpired: jest.fn<NotificationPort['sendMatchPendingExpired']>(),
    },
  };
  deps.matches.findDueForAdminNotice.mockResolvedValue([buildMatch()]);
  deps.matches.claimAdminNotice.mockResolvedValue(true);
  deps.notifications.sendMatchPendingExpired.mockResolvedValue('sent');
  return deps;
};

describe('NotifyExpiredMatchesUseCase', () => {
  let deps: ReturnType<typeof buildDeps>;
  let useCase: NotifyExpiredMatchesUseCase;

  beforeEach(() => {
    deps = buildDeps();
    useCase = new NotifyExpiredMatchesUseCase(
      deps as unknown as NotifyExpiredMatchesDependencies,
    );
  });

  it('busca pendientes vencidos sin aviso con límite de lote', async () => {
    await useCase.execute({ now: NOW });

    expect(deps.matches.findDueForAdminNotice).toHaveBeenCalledWith(NOW, BATCH_LIMIT);
    expect(deps.matches.claimAdminNotice).toHaveBeenCalledWith('match-1', NOW);
    expect(deps.notifications.sendMatchPendingExpired).toHaveBeenCalledWith({
      matchId: 'match-1',
      tenantId: 'tenant-1',
      winnerId: 'winner-1',
      loserId: 'loser-1',
      score: '6-2, 6-4',
      reportedAt: new Date(NOW.getTime() - 50 * HOUR_MS),
    });
  });

  it('usa new Date() cuando no se pasa now', async () => {
    const before = Date.now();
    await useCase.execute();
    const after = Date.now();

    const calledNow = deps.matches.findDueForAdminNotice.mock.calls[0]![0];
    expect(calledNow.getTime()).toBeGreaterThanOrEqual(before);
    expect(calledNow.getTime()).toBeLessThanOrEqual(after);
  });

  it('envía una sola vez y cuenta el resultado', async () => {
    const result = await useCase.execute({ now: NOW });

    expect(result).toEqual({ selected: 1, claimed: 1, sent: 1, failed: 0, skipped: 0 });
    expect(deps.notifications.sendMatchPendingExpired).toHaveBeenCalledTimes(1);
  });

  it('no duplica el envío cuando claimAdminNotice devuelve false', async () => {
    deps.matches.claimAdminNotice.mockResolvedValue(false);

    const result = await useCase.execute({ now: NOW });

    expect(result).toEqual({ selected: 1, claimed: 0, sent: 0, failed: 0, skipped: 1 });
    expect(deps.notifications.sendMatchPendingExpired).not.toHaveBeenCalled();
  });

  it('cuenta skipped cuando el puerto omite el envío', async () => {
    deps.notifications.sendMatchPendingExpired.mockResolvedValue('skipped');

    const result = await useCase.execute({ now: NOW });

    expect(result).toEqual({ selected: 1, claimed: 1, sent: 0, failed: 0, skipped: 1 });
  });

  it('un fallo de envío no interrumpe el resto del lote', async () => {
    deps.matches.findDueForAdminNotice.mockResolvedValue([
      buildMatch(),
      buildMatch({ id: 'match-2', winnerId: 'winner-2', loserId: 'loser-2' }),
      buildMatch({ id: 'match-3' }),
    ]);
    deps.notifications.sendMatchPendingExpired
      .mockRejectedValueOnce(new Error('SMTP caído'))
      .mockResolvedValueOnce('sent')
      .mockResolvedValueOnce('skipped');

    const result = await useCase.execute({ now: NOW });

    expect(result).toEqual({ selected: 3, claimed: 3, sent: 1, failed: 1, skipped: 1 });
    expect(deps.notifications.sendMatchPendingExpired).toHaveBeenCalledTimes(3);
  });

  it('cuenta fallo con errores no Error', async () => {
    deps.notifications.sendMatchPendingExpired.mockRejectedValue('boom');

    const result = await useCase.execute({ now: NOW });

    expect(result).toEqual({ selected: 1, claimed: 1, sent: 0, failed: 1, skipped: 0 });
  });
});
