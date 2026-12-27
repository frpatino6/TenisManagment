import { clubNow } from '../../domain/services/ClubTime';

/** Instante real en que empezó el mes en curso según la hora del club. */
export function clubMonthStart(now: Date = new Date()): Date {
    const local = clubNow(now);
    const offset = local.getTime() - now.getTime();
    return new Date(Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), 1) - offset);
}
