import { Types } from 'mongoose';
import { BookingModel, BookingDocument } from '../database/models/BookingModel';
import { PaymentModel } from '../database/models/PaymentModel';
import { ScheduleModel } from '../database/models/ScheduleModel';
import { TenantModel } from '../database/models/TenantModel';
import {
  BalanceSynchronizer,
  BookingRefund,
  CancellableBooking,
  CancellationBookingRepository,
  CancellationPaymentRepository,
  CancellationPolicyRepository,
  CancellationRecord,
  CancellationScheduleRepository,
} from '../../domain/repositories/CancellationRepositories';
import { resolveWindowHours } from '../../domain/services/CancellationPolicy';
import { BalanceService } from '../../application/services/BalanceService';

const CANCELLABLE_STATUSES = ['pending', 'confirmed'];
const BALANCE_CREDIT_METHODS = ['cash', 'card', 'transfer'];

function toCancellableBooking(doc: BookingDocument): CancellableBooking {
  return {
    id: doc._id.toString(),
    tenantId: doc.tenantId.toString(),
    studentId: doc.studentId.toString(),
    professorId: doc.professorId?.toString(),
    scheduleId: doc.scheduleId?.toString(),
    courtId: doc.courtId?.toString(),
    serviceType: doc.serviceType,
    status: doc.status,
    price: doc.price,
    bookingDate: doc.bookingDate,
    createdAt: doc.createdAt,
    refundedAmount: doc.refundedAmount,
    refundStatus: doc.refundStatus,
  };
}

export class MongoCancellationBookingRepository implements CancellationBookingRepository {
  async findByIdAndTenant(bookingId: string, tenantId: string): Promise<CancellableBooking | null> {
    const doc = await BookingModel.findOne({
      _id: new Types.ObjectId(bookingId),
      tenantId: new Types.ObjectId(tenantId),
    }).lean<BookingDocument>();
    return doc ? toCancellableBooking(doc) : null;
  }

  async markCancelled(bookingId: string, tenantId: string, record: CancellationRecord): Promise<boolean> {
    const updated = await BookingModel.findOneAndUpdate(
      {
        _id: new Types.ObjectId(bookingId),
        tenantId: new Types.ObjectId(tenantId),
        status: { $in: CANCELLABLE_STATUSES },
      },
      {
        $set: {
          status: 'cancelled',
          cancelledBy: record.cancelledBy,
          cancelledAt: record.cancelledAt,
          refundedAmount: record.refundedAmount,
          refundStatus: record.refundStatus,
          ...(record.cancellationReason && { cancellationReason: record.cancellationReason }),
        },
      },
      { new: true },
    );
    return updated !== null;
  }

  async markRefundDone(bookingId: string): Promise<void> {
    await BookingModel.updateOne(
      { _id: new Types.ObjectId(bookingId), refundStatus: 'pending' },
      { $set: { refundStatus: 'done' } },
    );
  }
}

export class MongoCancellationPaymentRepository implements CancellationPaymentRepository {
  async sumPaidByBooking(bookingId: string): Promise<number> {
    const result = await PaymentModel.aggregate([
      { $match: { bookingId: new Types.ObjectId(bookingId), status: 'paid' } },
      { $group: { _id: null, total: { $sum: '$amount' } } },
    ]);
    return result[0]?.total ?? 0;
  }

  async cancelPendingByBooking(bookingId: string): Promise<void> {
    await PaymentModel.updateMany(
      { bookingId: new Types.ObjectId(bookingId), status: 'pending' },
      { $set: { status: 'cancelled' } },
    );
  }

  async cancelPaidWalletByBooking(bookingId: string): Promise<void> {
    await PaymentModel.updateMany(
      { bookingId: new Types.ObjectId(bookingId), status: 'paid', method: 'wallet' },
      { $set: { status: 'cancelled' } },
    );
  }

  async convertPaidToBalanceCredit(bookingId: string): Promise<void> {
    const id = new Types.ObjectId(bookingId);
    await PaymentModel.updateMany(
      { bookingId: id, status: 'paid', method: { $in: BALANCE_CREDIT_METHODS } },
      { $set: { refundedBookingId: id }, $unset: { bookingId: '', professorId: '' } },
    );
  }
}

export class MongoCancellationScheduleRepository implements CancellationScheduleRepository {
  async findStartTime(scheduleId: string): Promise<Date | null> {
    const schedule = await ScheduleModel.findById(scheduleId).select('startTime').lean();
    return schedule?.startTime ?? null;
  }

  async releaseIfBookedBy(scheduleId: string, studentId: string): Promise<boolean> {
    const result = await ScheduleModel.updateOne(
      { _id: new Types.ObjectId(scheduleId), studentId: new Types.ObjectId(studentId) },
      { $set: { isAvailable: true, status: 'cancelled' }, $unset: { studentId: '' } },
    );
    return result.modifiedCount > 0;
  }
}

export class MongoCancellationPolicyRepository implements CancellationPolicyRepository {
  async getWindowHours(tenantId: string): Promise<number> {
    const tenant = await TenantModel.findById(tenantId).select('config.cancellationPolicy').lean();
    return resolveWindowHours(tenant?.config?.cancellationPolicy?.windowHours);
  }
}

export class BalanceServiceSynchronizer implements BalanceSynchronizer {
  constructor(private readonly balanceService: BalanceService = new BalanceService()) {}

  syncBalance(studentId: string, tenantId: string): Promise<number> {
    return this.balanceService.syncBalance(studentId, tenantId);
  }

  recordRefund(refund: BookingRefund): Promise<void> {
    return this.balanceService.recordRefund(refund);
  }
}
