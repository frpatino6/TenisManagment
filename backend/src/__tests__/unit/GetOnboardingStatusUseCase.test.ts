import { GetOnboardingStatusUseCase } from '../../application/use-cases/GetOnboardingStatusUseCase';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';

describe('GetOnboardingStatusUseCase', () => {
  let useCase: GetOnboardingStatusUseCase;

  beforeEach(() => {
    useCase = new GetOnboardingStatusUseCase();
    jest.clearAllMocks();
  });

  describe('execute', () => {
    it('debe retornar estado completo si el tenant ya tiene completedAt', async () => {
      const tenantId = '507f1f77bcf86cd799439011';
      const completedAt = new Date('2024-01-01');

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            logo: 'logo.png',
            operatingHours: {
              schedule: [{ dayOfWeek: 1, open: '08:00', close: '20:00' }],
            },
            basePricing: {
              individualClass: 50000,
            },
          },
          onboarding: {
            steps: {
              profile: true,
              hours: true,
              courts: true,
              pricing: true,
              professors: true,
            },
            completedAt,
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(2);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(3);

      const result = await useCase.execute(tenantId);

      expect(result.isComplete).toBe(true);
      expect(result.completedAt).toEqual(completedAt);
      expect(result.steps).toEqual({
        profile: true,
        hours: true,
        courts: true,
        pricing: true,
        professors: true,
      });
    });

    it('debe recalcular y quitar completedAt si los datos reales están incompletos', async () => {
      const tenantId = '507f1f77bcf86cd799439011';
      const completedAt = new Date('2024-01-01');

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            logo: 'logo.png',
            operatingHours: {
              schedule: [{ dayOfWeek: 1, open: '08:00', close: '20:00' }],
            },
            basePricing: {
              individualClass: 50000,
            },
          },
          onboarding: {
            steps: {
              profile: true,
              hours: true,
              courts: true,
              pricing: true,
              professors: true,
            },
            completedAt,
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(0);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(1);
      const updateSpy = jest.spyOn(TenantModel, 'findByIdAndUpdate').mockResolvedValue({} as any);

      const result = await useCase.execute(tenantId);

      expect(result.isComplete).toBe(false);
      expect(result.completedAt).toBeUndefined();
      expect(result.steps.courts).toBe(false);
      expect(updateSpy).toHaveBeenCalledWith(tenantId, {
        $set: { 'onboarding.steps': result.steps },
        $unset: { 'onboarding.completedAt': '' },
      });
    });

    it('debe calcular estado desde datos reales si no tiene completedAt', async () => {
      const tenantId = '507f1f77bcf86cd799439011';

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            logo: 'logo.png',
            operatingHours: {
              schedule: [{ dayOfWeek: 1, open: '08:00', close: '20:00' }],
            },
            basePricing: {
              individualClass: 50000,
            },
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(2);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(3);

      const updateSpy = jest.spyOn(TenantModel, 'findByIdAndUpdate').mockResolvedValue({} as any);

      const result = await useCase.execute(tenantId);

      expect(result.isComplete).toBe(true);
      expect(result.steps).toEqual({
        profile: true,
        hours: true,
        courts: true,
        pricing: true,
        professors: true,
      });
      expect(updateSpy).toHaveBeenCalledWith(tenantId, {
        onboarding: {
          steps: result.steps,
          completedAt: expect.any(Date),
        },
      });
    });

    it('debe marcar profile como incompleto si falta logo', async () => {
      const tenantId = '507f1f77bcf86cd799439011';

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            operatingHours: {
              schedule: [{ dayOfWeek: 1, open: '08:00', close: '20:00' }],
            },
            basePricing: {
              individualClass: 50000,
            },
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(2);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(3);
      jest.spyOn(TenantModel, 'findByIdAndUpdate').mockResolvedValue({} as any);

      const result = await useCase.execute(tenantId);

      expect(result.isComplete).toBe(false);
      expect(result.steps.profile).toBe(false);
      expect(result.completedAt).toBeUndefined();
    });

    it('debe marcar hours como incompleto si no tiene horarios', async () => {
      const tenantId = '507f1f77bcf86cd799439011';

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            logo: 'logo.png',
            basePricing: {
              individualClass: 50000,
            },
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(2);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(3);
      jest.spyOn(TenantModel, 'findByIdAndUpdate').mockResolvedValue({} as any);

      const result = await useCase.execute(tenantId);

      expect(result.isComplete).toBe(false);
      expect(result.steps.hours).toBe(false);
    });

    it('debe marcar courts como incompleto si no tiene canchas', async () => {
      const tenantId = '507f1f77bcf86cd799439011';

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            logo: 'logo.png',
            operatingHours: {
              schedule: [{ dayOfWeek: 1, open: '08:00', close: '20:00' }],
            },
            basePricing: {
              individualClass: 50000,
            },
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(0);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(3);
      jest.spyOn(TenantModel, 'findByIdAndUpdate').mockResolvedValue({} as any);

      const result = await useCase.execute(tenantId);

      expect(result.isComplete).toBe(false);
      expect(result.steps.courts).toBe(false);
    });

    it('debe marcar pricing como incompleto si no tiene precios', async () => {
      const tenantId = '507f1f77bcf86cd799439011';

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            logo: 'logo.png',
            operatingHours: {
              schedule: [{ dayOfWeek: 1, open: '08:00', close: '20:00' }],
            },
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(2);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(3);
      jest.spyOn(TenantModel, 'findByIdAndUpdate').mockResolvedValue({} as any);

      const result = await useCase.execute(tenantId);

      expect(result.isComplete).toBe(false);
      expect(result.steps.pricing).toBe(false);
    });

    it('debe considerar completa la configuración si solo faltan profesores', async () => {
      const tenantId = '507f1f77bcf86cd799439011';

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            logo: 'logo.png',
            operatingHours: {
              schedule: [{ dayOfWeek: 1, open: '08:00', close: '20:00' }],
            },
            basePricing: {
              individualClass: 50000,
            },
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(2);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(0);
      jest.spyOn(TenantModel, 'findByIdAndUpdate').mockResolvedValue({} as any);

      const result = await useCase.execute(tenantId);

      expect(result.isComplete).toBe(true);
      expect(result.steps.professors).toBe(false);
      expect(result.completedAt).toBeInstanceOf(Date);
    });

    it('debe aceptar horarios en formato legacy', async () => {
      const tenantId = '507f1f77bcf86cd799439011';

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            logo: 'logo.png',
            operatingHours: {
              open: '08:00',
              close: '20:00',
              daysOfWeek: [1, 2, 3, 4, 5],
            },
            basePricing: {
              individualClass: 50000,
            },
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(2);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(3);
      jest.spyOn(TenantModel, 'findByIdAndUpdate').mockResolvedValue({} as any);

      const result = await useCase.execute(tenantId);

      expect(result.steps.hours).toBe(true);
    });

    it('debe lanzar error si el tenant no existe', async () => {
      const tenantId = '507f1f77bcf86cd799439011';

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue(null),
      });

      await expect(useCase.execute(tenantId)).rejects.toThrow('Tenant not found');
    });
  });
});
