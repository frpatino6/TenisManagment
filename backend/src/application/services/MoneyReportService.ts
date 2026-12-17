import { FilterQuery, Types } from 'mongoose';
import { PaymentDocument, PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { BalanceService } from './BalanceService';

type EntityId = Types.ObjectId | string;

export interface DateRange {
    start?: Date;
    end?: Date;
}

export interface MoneyScope {
    tenantId?: EntityId;
    professorId?: EntityId;
    studentId?: EntityId;
    range?: DateRange;
}

export interface MoneyTotal {
    total: number;
    count: number;
}

export interface Receivable {
    pending: number;
    accrued: number;
    total: number;
}

export interface MoneyEntry {
    amount: number;
    date: Date;
    method: PaymentDocument['method'];
    bookingId?: string;
    professorId?: string;
    studentId?: string;
}

/**
 * Single definition of the club money figures. An omitted scope field means "all".
 *
 * - Collected: `paid` payments whose method is not `wallet`.
 * - Receivable: `pending` payments plus completed bookings without any payment. Never added to collected.
 * - Professor earnings: `paid` payments of the professor including `wallet`.
 * - Student spent: `paid` payments whose method is not `wallet`.
 * - Student credit: sum of the positive balances of a club.
 *
 * Periods use the payment `date` (`createdAt` when missing) and `bookingDate` for accrued bookings.
 */
export class MoneyReportService {
    constructor(private readonly balanceService: BalanceService = new BalanceService()) {}

    async getCollectedPayments(scope: MoneyScope): Promise<MoneyEntry[]> {
        return this.findPayments(scope, { status: 'paid', method: { $ne: 'wallet' } });
    }

    async getCollected(scope: MoneyScope): Promise<MoneyTotal> {
        return this.summarize(await this.getCollectedPayments(scope));
    }

    async getProfessorEarningsPayments(
        scope: MoneyScope & { professorId: EntityId }
    ): Promise<MoneyEntry[]> {
        return this.findPayments(scope, { status: 'paid' });
    }

    async getProfessorEarnings(scope: MoneyScope & { professorId: EntityId }): Promise<MoneyTotal> {
        return this.summarize(await this.getProfessorEarningsPayments(scope));
    }

    async getReceivable(scope: MoneyScope): Promise<Receivable> {
        const pendingPayments = await this.findPayments(scope, {
            status: 'pending',
            method: { $ne: 'wallet' },
        });
        const pending = this.summarize(pendingPayments).total;
        const accrued = await this.getAccrued(scope);

        return { pending, accrued, total: pending + accrued };
    }

    async getStudentSpent(scope: MoneyScope & { studentId: EntityId }): Promise<number> {
        return (await this.getCollected(scope)).total;
    }

    async countPaid(scope: MoneyScope): Promise<number> {
        return (await this.findPayments(scope, { status: 'paid' })).length;
    }

    async studentCredit(tenantId: EntityId): Promise<number> {
        const balances = await this.balanceService.getBulkBalances(tenantId);
        return Array.from(balances.values()).reduce((sum, balance) => sum + Math.max(balance, 0), 0);
    }

    private async findPayments(
        scope: MoneyScope,
        criteria: FilterQuery<PaymentDocument>
    ): Promise<MoneyEntry[]> {
        const payments = await PaymentModel.find({
            ...this.scopeFilter(scope, 'date'),
            ...criteria,
        }).lean();

        return payments.map((payment) => ({
            amount: payment.amount,
            date: payment.date ?? payment.createdAt,
            method: payment.method,
            bookingId: payment.bookingId?.toString(),
            professorId: payment.professorId?.toString(),
            studentId: payment.studentId?.toString(),
        }));
    }

    private async getAccrued(scope: MoneyScope): Promise<number> {
        const bookings = await BookingModel.find({
            ...this.scopeFilter(scope, 'bookingDate'),
            status: 'completed',
        }).lean();
        if (bookings.length === 0) return 0;

        const payments = await PaymentModel.find({
            bookingId: { $in: bookings.map((booking) => booking._id) },
            status: { $in: ['paid', 'pending'] },
        }).lean();
        const coveredIds = new Set(payments.map((payment) => payment.bookingId?.toString()));

        return bookings
            .filter((booking) => !coveredIds.has(booking._id.toString()))
            .reduce((sum, booking) => sum + (booking.price || 0), 0);
    }

    private scopeFilter(scope: MoneyScope, dateField: 'date' | 'bookingDate') {
        const filter: Record<string, Types.ObjectId | { $gte?: Date; $lte?: Date }> = {};
        if (scope.tenantId) filter.tenantId = new Types.ObjectId(scope.tenantId.toString());
        if (scope.professorId) filter.professorId = new Types.ObjectId(scope.professorId.toString());
        if (scope.studentId) filter.studentId = new Types.ObjectId(scope.studentId.toString());
        if (scope.range?.start || scope.range?.end) {
            filter[dateField] = {
                ...(scope.range.start && { $gte: scope.range.start }),
                ...(scope.range.end && { $lte: scope.range.end }),
            };
        }
        return filter;
    }

    private summarize(entries: MoneyEntry[]): MoneyTotal {
        return {
            total: entries.reduce((sum, entry) => sum + entry.amount, 0),
            count: entries.length,
        };
    }
}
