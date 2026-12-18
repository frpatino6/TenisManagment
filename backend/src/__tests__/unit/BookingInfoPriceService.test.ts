import { describe, it, expect, jest, beforeEach } from '@jest/globals';
import { Types } from 'mongoose';
import { BookingInfoPriceService } from '../../application/services/BookingInfoPriceService';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { SystemConfigModel } from '../../infrastructure/database/models/SystemConfigModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';

describe('BookingInfoPriceService', () => {
  const service = new BookingInfoPriceService();
  const tenantId = new Types.ObjectId().toString();
  const scheduleId = new Types.ObjectId().toString();
  const courtId = new Types.ObjectId().toString();

  beforeEach(() => {
    jest.restoreAllMocks();
  });

  const mockLessonSources = (
    professorPricing: Record<string, number> | undefined,
    tenantPricing: Record<string, number> | undefined
  ) => {
    jest.spyOn(ScheduleModel, 'findOne').mockResolvedValue({ professorId: new Types.ObjectId() } as never);
    jest.spyOn(ProfessorModel, 'findById').mockResolvedValue({ pricing: professorPricing } as never);
    jest.spyOn(SystemConfigModel, 'findOne').mockResolvedValue(
      { value: { individualClass: 100, groupClass: 60, courtRental: 30 } } as never
    );
    jest.spyOn(ProfessorTenantModel, 'findOne').mockResolvedValue(
      (tenantPricing ? { pricing: tenantPricing } : null) as never
    );
  };

  it('uses the tenant price over the professor and base prices for lessons', async () => {
    mockLessonSources({ individualClass: 90 }, { individualClass: 70 });

    expect(await service.resolvePrice(tenantId, { scheduleId, serviceType: 'individual_class' })).toBe(70);
  });

  it('uses the professor price when the tenant has none', async () => {
    mockLessonSources({ groupClass: 55 }, undefined);

    expect(await service.resolvePrice(tenantId, { scheduleId, serviceType: 'group_class' })).toBe(55);
  });

  it('falls back to the base price for lessons', async () => {
    mockLessonSources(undefined, undefined);

    expect(await service.resolvePrice(tenantId, { scheduleId, serviceType: 'individual_class' })).toBe(100);
  });

  it('rejects a schedule outside the tenant', async () => {
    jest.spyOn(ScheduleModel, 'findOne').mockResolvedValue(null as never);

    await expect(service.resolvePrice(tenantId, { scheduleId, serviceType: 'individual_class' })).rejects.toThrow(
      'Horario no encontrado'
    );
  });

  it('rejects an invalid lesson service type', async () => {
    mockLessonSources(undefined, undefined);

    await expect(service.resolvePrice(tenantId, { scheduleId, serviceType: 'other' })).rejects.toThrow(
      'serviceType no válido'
    );
  });

  it('prices a court rental by hourly price and duration', async () => {
    jest.spyOn(CourtModel, 'findOne').mockResolvedValue({ price: 40000 } as never);

    const price = await service.resolvePrice(tenantId, {
      serviceType: 'court_rental',
      courtId,
      startTime: '2030-01-10T10:00:00.000Z',
      endTime: '2030-01-10T11:30:00.000Z',
    });

    expect(price).toBe(60000);
  });

  it('prices a zero-price court as 0', async () => {
    jest.spyOn(CourtModel, 'findOne').mockResolvedValue({ price: 0 } as never);

    const price = await service.resolvePrice(tenantId, {
      serviceType: 'court_rental',
      courtId,
      startTime: '2030-01-10T10:00:00.000Z',
      endTime: '2030-01-10T11:00:00.000Z',
    });

    expect(price).toBe(0);
  });

  it('rejects a court rental without court or times', async () => {
    await expect(service.resolvePrice(tenantId, { serviceType: 'court_rental' })).rejects.toThrow('son requeridos');
  });
});
