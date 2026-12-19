export interface BasePricing {
  individualClass: number;
  groupClass: number;
  courtRental: number;
}

export type LessonServiceType = 'individual_class' | 'group_class';

const LESSON_PRICE_KEYS: Record<LessonServiceType, 'individualClass' | 'groupClass'> = {
  individual_class: 'individualClass',
  group_class: 'groupClass',
};

const MS_PER_HOUR = 60 * 60 * 1000;

export class BookingPriceService {
  static calculateCourtPrice(hourlyPrice: number, startTime: Date, endTime: Date): number {
    const hours = (endTime.getTime() - startTime.getTime()) / MS_PER_HOUR;
    if (!Number.isFinite(hourlyPrice) || hourlyPrice < 0 || !(hours > 0)) {
      throw new Error('No se pudo calcular el precio de la cancha');
    }
    return Math.round(hourlyPrice * hours * 100) / 100;
  }

  static resolveEffectivePricing(
    basePricing: BasePricing,
    professorPricing?: Partial<BasePricing> | null,
    tenantPricing?: Partial<BasePricing> | null
  ): BasePricing {
    return {
      individualClass:
        tenantPricing?.individualClass ?? professorPricing?.individualClass ?? basePricing.individualClass,
      groupClass: tenantPricing?.groupClass ?? professorPricing?.groupClass ?? basePricing.groupClass,
      courtRental: tenantPricing?.courtRental ?? professorPricing?.courtRental ?? basePricing.courtRental,
    };
  }

  static resolveLessonPrice(
    serviceType: string,
    professorPricing: Partial<BasePricing> | undefined,
    basePricing: BasePricing,
    tenantPricing?: Partial<BasePricing> | null
  ): number | null {
    if (serviceType !== 'individual_class' && serviceType !== 'group_class') {
      return null;
    }
    const key = LESSON_PRICE_KEYS[serviceType];
    const price = BookingPriceService.resolveEffectivePricing(basePricing, professorPricing, tenantPricing)[key];
    return typeof price === 'number' && price > 0 ? price : null;
  }
}
