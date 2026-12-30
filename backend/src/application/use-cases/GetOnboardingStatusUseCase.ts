import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';

export interface OnboardingStatus {
  steps: {
    profile: boolean;
    hours: boolean;
    courts: boolean;
    pricing: boolean;
    professors: boolean;
  };
  completedAt?: Date;
  isComplete: boolean;
}

/**
 * Calcula el estado del onboarding de un club basándose en datos reales.
 * No usa banderas manuales para evitar desincronización.
 */
export class GetOnboardingStatusUseCase {
  async execute(tenantId: string): Promise<OnboardingStatus> {
    const tenant = await TenantModel.findById(tenantId).lean();
    
    if (!tenant) {
      throw new Error('Tenant not found');
    }

    const steps = {
      profile: await this.checkProfile(tenant),
      hours: await this.checkHours(tenant),
      courts: await this.checkCourts(tenantId),
      pricing: await this.checkPricing(tenant),
      professors: await this.checkProfessors(tenantId),
    };

    const isComplete = Boolean(steps.profile && steps.hours && steps.courts && steps.pricing);
    const storedCompletedAt = tenant.onboarding?.completedAt;
    let completedAt: Date | undefined;

    if (isComplete) {
      if (storedCompletedAt) {
        completedAt = storedCompletedAt;
      } else {
        completedAt = new Date();
        await TenantModel.findByIdAndUpdate(tenantId, {
          onboarding: {
            steps,
            completedAt,
          },
        });
      }
    } else if (storedCompletedAt) {
      await TenantModel.findByIdAndUpdate(tenantId, {
        $set: { 'onboarding.steps': steps },
        $unset: { 'onboarding.completedAt': '' },
      });
    }

    return {
      steps,
      completedAt,
      isComplete,
    };
  }

  private async checkProfile(tenant: any): Promise<boolean> {
    // Profile está completo si tiene nombre, logo y configuración básica
    return Boolean(
      tenant.name &&
      tenant.config?.logo
    );
  }

  private async checkHours(tenant: any): Promise<boolean> {
    // Hours está completo si tiene horarios configurados
    const hours = tenant.config?.operatingHours;
    if (!hours) return false;
    
    // Verificar formato nuevo (schedule) o legacy
    const hasSchedule = Boolean(hours.schedule && hours.schedule.length > 0);
    const hasLegacy = Boolean(hours.open && hours.close && hours.daysOfWeek && hours.daysOfWeek.length > 0);
    
    return hasSchedule || hasLegacy;
  }

  private async checkCourts(tenantId: string): Promise<boolean> {
    // Courts está completo si tiene al menos una cancha
    const courtCount = await CourtModel.countDocuments({ tenantId });
    return courtCount > 0;
  }

  private async checkPricing(tenant: any): Promise<boolean> {
    // Pricing está completo si tiene precios configurados
    const pricing = tenant.config?.basePricing;
    if (!pricing) return false;
    
    return Boolean(
      pricing.individualClass !== undefined ||
      pricing.groupClass !== undefined ||
      pricing.courtRental !== undefined
    );
  }

  private async checkProfessors(tenantId: string): Promise<boolean> {
    // Professors está completo si tiene al menos un profesor (opcional)
    const professorCount = await ProfessorTenantModel.countDocuments({
      tenantId,
      isActive: true,
    });
    return professorCount > 0;
  }
}
