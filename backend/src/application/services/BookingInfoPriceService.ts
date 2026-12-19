import { Types } from 'mongoose';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { SystemConfigModel } from '../../infrastructure/database/models/SystemConfigModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { BasePricing, BookingPriceService } from './BookingPriceService';

export interface BookingPriceInfo {
  scheduleId?: string;
  serviceType: string;
  courtId?: string;
  startTime?: string | Date;
  endTime?: string | Date;
}

const DEFAULT_BASE_PRICING: BasePricing = {
  individualClass: 50000,
  groupClass: 35000,
  courtRental: 25000,
};

export class BookingInfoPriceService {
  async resolvePrice(tenantId: string, info: BookingPriceInfo): Promise<number> {
    if (info.serviceType === 'court_rental') {
      return this.resolveCourtPrice(tenantId, info);
    }
    return this.resolveLessonPrice(tenantId, info);
  }

  private async resolveLessonPrice(tenantId: string, info: BookingPriceInfo): Promise<number> {
    if (!info.scheduleId || !Types.ObjectId.isValid(info.scheduleId)) {
      throw new Error('scheduleId es requerido para calcular el precio de la clase');
    }
    const schedule = await ScheduleModel.findOne({
      _id: new Types.ObjectId(info.scheduleId),
      tenantId: new Types.ObjectId(tenantId),
    });
    if (!schedule) {
      throw new Error('Horario no encontrado para calcular el precio');
    }
    const professor = await ProfessorModel.findById(schedule.professorId);
    if (!professor) {
      throw new Error('Profesor no encontrado para calcular el precio');
    }
    const baseConfig = await SystemConfigModel.findOne({ key: 'base_pricing' });
    const professorTenant = await ProfessorTenantModel.findOne({
      professorId: schedule.professorId,
      tenantId: new Types.ObjectId(tenantId),
    });
    const price = BookingPriceService.resolveLessonPrice(
      info.serviceType,
      professor.pricing,
      baseConfig?.value || DEFAULT_BASE_PRICING,
      professorTenant?.pricing
    );
    if (price === null) {
      throw new Error('serviceType no válido para una clase');
    }
    return price;
  }

  private async resolveCourtPrice(tenantId: string, info: BookingPriceInfo): Promise<number> {
    if (!info.courtId || !Types.ObjectId.isValid(info.courtId) || !info.startTime || !info.endTime) {
      throw new Error('courtId, startTime y endTime son requeridos para calcular el precio de la cancha');
    }
    const court = await CourtModel.findOne({
      _id: new Types.ObjectId(info.courtId),
      tenantId: new Types.ObjectId(tenantId),
    });
    if (!court) {
      throw new Error('Cancha no encontrada para calcular el precio');
    }
    return BookingPriceService.calculateCourtPrice(court.price, new Date(info.startTime), new Date(info.endTime));
  }
}
