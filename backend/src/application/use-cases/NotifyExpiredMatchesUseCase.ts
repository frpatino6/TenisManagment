import { IMatchRepository } from '../../domain/repositories/IMatchRepository';
import { NotificationPort } from '../../domain/services/NotificationPort';
import { Logger } from '../../infrastructure/services/Logger';

export interface NotifyExpiredMatchesInput {
  now?: Date;
}

export interface NotifyExpiredMatchesResult {
  selected: number;
  claimed: number;
  sent: number;
  failed: number;
  skipped: number;
}

export interface NotifyExpiredMatchesDependencies {
  matches: IMatchRepository;
  notifications: NotificationPort;
}

const BATCH_LIMIT = 100;

/**
 * Avisa una sola vez al administrador del club de los partidos pendientes
 * vencidos. Cada partido se reclama de forma atómica (`adminNotifiedAt`) antes
 * de enviar; un fallo de correo se registra y no interrumpe el lote.
 */
export class NotifyExpiredMatchesUseCase {
  private readonly logger = new Logger({ useCase: 'NotifyExpiredMatchesUseCase' });

  constructor(private readonly deps: NotifyExpiredMatchesDependencies) {}

  async execute(input: NotifyExpiredMatchesInput = {}): Promise<NotifyExpiredMatchesResult> {
    const now = input.now ?? new Date();
    const due = await this.deps.matches.findDueForAdminNotice(now, BATCH_LIMIT);

    let claimed = 0;
    let sent = 0;
    let failed = 0;
    let skipped = 0;

    for (const match of due) {
      const matchId = match.id;
      if (!matchId) {
        skipped += 1;
        continue;
      }
      const won = await this.deps.matches.claimAdminNotice(matchId, now);
      if (!won) {
        skipped += 1;
        continue;
      }
      claimed += 1;
      try {
        const delivery = await this.deps.notifications.sendMatchPendingExpired({
          matchId,
          tenantId: match.tenantId,
          winnerId: match.winnerId,
          loserId: match.loserId,
          score: match.score,
          reportedAt: match.date,
        });
        if (delivery === 'skipped') {
          skipped += 1;
        } else {
          sent += 1;
        }
      } catch (error) {
        failed += 1;
        this.logger.warn('No se pudo enviar el aviso de partido vencido', {
          matchId,
          errorName: error instanceof Error ? error.name : String(error),
        });
      }
    }

    this.logger.info('Avisos de partidos vencidos procesados', {
      selected: due.length,
      claimed,
      sent,
      failed,
      skipped,
    });
    return { selected: due.length, claimed, sent, failed, skipped };
  }
}
