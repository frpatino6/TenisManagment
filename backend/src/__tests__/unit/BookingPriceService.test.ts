import { describe, it, expect } from '@jest/globals';
import { BookingPriceService } from '../../application/services/BookingPriceService';

const base = { individualClass: 50000, groupClass: 35000, courtRental: 25000 };

describe('BookingPriceService', () => {
  const start = new Date('2031-01-10T10:00:00.000Z');

  it('calcula el precio de cancha por duración', () => {
    expect(BookingPriceService.calculateCourtPrice(20000, start, new Date('2031-01-10T11:00:00.000Z'))).toBe(20000);
    expect(BookingPriceService.calculateCourtPrice(20000, start, new Date('2031-01-10T11:30:00.000Z'))).toBe(30000);
    expect(BookingPriceService.calculateCourtPrice(20000, start, new Date('2031-01-10T12:00:00.000Z'))).toBe(40000);
  });

  it('lanza error con precio o duración inválidos', () => {
    expect(() => BookingPriceService.calculateCourtPrice(-1, start, new Date('2031-01-10T11:00:00.000Z'))).toThrow();
    expect(BookingPriceService.calculateCourtPrice(0, start, new Date('2031-01-10T11:00:00.000Z'))).toBe(0);
    expect(() => BookingPriceService.calculateCourtPrice(100, start, start)).toThrow();
  });

  it('usa el precio del profesor y cae al base', () => {
    expect(BookingPriceService.resolveLessonPrice('individual_class', { individualClass: 70000 }, base)).toBe(70000);
    expect(BookingPriceService.resolveLessonPrice('group_class', undefined, base)).toBe(35000);
  });

  it('devuelve null para tipos no válidos', () => {
    expect(BookingPriceService.resolveLessonPrice('court_rental', undefined, base)).toBeNull();
  });
});
