import { describe, it, expect, jest, afterEach } from '@jest/globals';
import { clubNow } from '../../domain/services/ClubTime';

describe('clubNow', () => {
  afterEach(() => {
    jest.useRealTimers();
  });

  it('usa America/Bogota por defecto', () => {
    expect(clubNow(new Date('2026-12-15T15:30:45.123Z')).toISOString()).toBe('2026-12-15T10:30:45.123Z');
  });

  it('retrocede de día y de año cuando corresponde', () => {
    expect(clubNow(new Date('2027-01-01T03:00:00.000Z')).toISOString()).toBe('2026-12-31T22:00:00.000Z');
  });

  it('devuelve las 00 horas a medianoche del club', () => {
    expect(clubNow(new Date('2026-12-15T05:00:00.000Z')).toISOString()).toBe('2026-12-15T00:00:00.000Z');
  });

  it('respeta la zona indicada', () => {
    const instant = new Date('2026-07-15T12:00:00.000Z');
    expect(clubNow(instant, 'Europe/Madrid').toISOString()).toBe('2026-07-15T14:00:00.000Z');
  });

  it('toma el instante actual si no recibe uno', () => {
    jest.useFakeTimers().setSystemTime(new Date('2026-12-15T15:00:00.000Z'));
    expect(clubNow().toISOString()).toBe('2026-12-15T10:00:00.000Z');
  });
});
