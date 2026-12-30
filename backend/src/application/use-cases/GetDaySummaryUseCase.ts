import { Types } from 'mongoose';
import { clubNow } from '../../domain/services/ClubTime';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { MoneyReportService } from '../services/MoneyReportService';

const DAY_MS = 24 * 60 * 60 * 1000;

export interface DaySummaryBookings {
  total: number;
  confirmed: number;
  pending: number;
}

export interface DaySummary {
  date: string;
  bookings: DaySummaryBookings;
  collected: number;
  receivable: number;
  studentCredit: number;
}

export class GetDaySummaryUseCase {
  constructor(private readonly moneyReportService: MoneyReportService) {}

  async execute(tenantId: string, now: Date = new Date()): Promise<DaySummary> {
    const localNow = clubNow(now);
    const start = new Date(
      Date.UTC(localNow.getUTCFullYear(), localNow.getUTCMonth(), localNow.getUTCDate())
    );
    const end = new Date(start.getTime() + DAY_MS - 1);
    const date = start.toISOString().slice(0, 10);
    const tenantObjectId = new Types.ObjectId(tenantId);
    const range = { start, end };
    const bookingFilter = { tenantId: tenantObjectId, bookingDate: { $gte: start, $lte: end } };

    const [total, confirmed, pending, collected, receivable, studentCredit] = await Promise.all([
      BookingModel.countDocuments({ ...bookingFilter, status: { $ne: 'cancelled' } }),
      BookingModel.countDocuments({ ...bookingFilter, status: 'confirmed' }),
      BookingModel.countDocuments({ ...bookingFilter, status: 'pending' }),
      this.moneyReportService.getCollected({ tenantId, range }),
      this.moneyReportService.getReceivable({ tenantId, range }),
      this.moneyReportService.studentCredit(tenantId),
    ]);

    return {
      date,
      bookings: { total, confirmed, pending },
      collected: collected.total,
      receivable: receivable.total,
      studentCredit,
    };
  }
}
