import { GetOnboardingStatusUseCase } from '../../application/use-cases/GetOnboardingStatusUseCase';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { BookingService } from '../../application/services/BookingService';
import { TenantService } from '../../application/services/TenantService';
import { TenantOnboardingIncompleteError } from '../../domain/errors/TenantOnboardingErrors';

describe('BookingService - Onboarding Guard Integration', () => {
  describe('Onboarding validation logic', () => {
    it('debe detectar cuando faltan horarios', async () => {
      const tenantId = '507f1f77bcf86cd799439011';

      jest.spyOn(TenantModel, 'findById').mockReturnValue({
        lean: jest.fn().mockResolvedValue({
          _id: tenantId,
          name: 'Test Club',
          config: {
            logo: 'logo.png',
            // Sin horarios
            basePricing: {
              individualClass: 50000,
            },
          },
        }),
      });

      jest.spyOn(CourtModel, 'countDocuments').mockResolvedValue(2);
      jest.spyOn(ProfessorTenantModel, 'countDocuments').mockResolvedValue(3);

      const useCase = new GetOnboardingStatusUseCase();
      const status = await useCase.execute(tenantId);

      expect(status.isComplete).toBe(false);
      expect(status.steps.hours).toBe(false);
      expect(status.steps.courts).toBe(true);
      expect(status.steps.pricing).toBe(true);
      expect(status.steps.professors).toBe(true);
    });

    it('debe detectar cuando faltan canchas', async () => {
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

      const useCase = new GetOnboardingStatusUseCase();
      const status = await useCase.execute(tenantId);

      expect(status.isComplete).toBe(false);
      expect(status.steps.courts).toBe(false);
      expect(status.steps.hours).toBe(true);
    });

    it('debe marcar como completo cuando todo está configurado', async () => {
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
      jest.spyOn(TenantModel, 'findByIdAndUpdate').mockResolvedValue({} as any);

      const useCase = new GetOnboardingStatusUseCase();
      const status = await useCase.execute(tenantId);

      expect(status.isComplete).toBe(true);
      expect(status.completedAt).toBeDefined();
    });

    it('debe construir mensaje de error con pasos faltantes', () => {
      const missingSteps: string[] = [];
      const status = {
        steps: {
          profile: true,
          hours: false,
          courts: false,
          pricing: true,
          professors: true,
        },
      };

      if (!status.steps.courts) missingSteps.push('canchas');
      if (!status.steps.hours) missingSteps.push('horarios');

      const errorMessage = `El club no está configurado completamente. Faltan: ${missingSteps.join(', ')}`;
      
      expect(errorMessage).toBe('El club no está configurado completamente. Faltan: canchas, horarios');
    });

    it('lanza TenantOnboardingIncompleteError con los pasos faltantes al reservar', async () => {
      jest.spyOn(TenantService.prototype, 'getTenantById').mockResolvedValue(null);
      const onboardingStatus = {
        execute: jest.fn().mockResolvedValue({
          steps: { profile: true, hours: false, courts: false, pricing: true, professors: true },
          isComplete: false,
        }),
      } as unknown as GetOnboardingStatusUseCase;
      const service = new BookingService(onboardingStatus);

      const attempt = service.createBooking({
        tenantId: '507f1f77bcf86cd799439011',
        studentId: '507f1f77bcf86cd799439012',
        courtId: '507f1f77bcf86cd799439013',
        startTime: new Date(),
        endTime: new Date(),
        serviceType: 'court_rental',
        price: 0,
      });

      await expect(attempt).rejects.toBeInstanceOf(TenantOnboardingIncompleteError);
      await expect(attempt).rejects.toMatchObject({
        httpStatus: 403,
        missingSteps: ['horarios', 'canchas'],
        message: 'El club no está configurado completamente. Faltan: horarios, canchas',
      });
    });
  });
});
