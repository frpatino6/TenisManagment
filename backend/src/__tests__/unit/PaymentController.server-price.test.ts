import { describe, it, expect, jest, beforeEach } from '@jest/globals';
import { Types } from 'mongoose';
import { PaymentController } from '../../application/controllers/PaymentController';
import { BookingInfoPriceService } from '../../application/services/BookingInfoPriceService';
import { BookingService } from '../../application/services/BookingService';
import { TransactionModel } from '../../infrastructure/database/models/TransactionModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';

jest.mock('../../application/services/BalanceService', () => ({
  BalanceService: jest.fn().mockImplementation(() => ({
    recordOnlinePayment: jest.fn().mockResolvedValue(undefined),
  })),
}));

describe('PaymentController auto-booking uses the server price', () => {
  const tenantId = new Types.ObjectId();
  const studentId = new Types.ObjectId();
  const scheduleId = new Types.ObjectId().toString();
  const gateway = { validateTransaction: jest.fn(), getTransactionStatus: jest.fn() };
  let controller: PaymentController;
  let createBooking: jest.SpiedFunction<BookingService['createBooking']>;
  let savedPayments: Array<{ amount: number; concept: string }>;

  const buildRes = () => {
    const res = { status: jest.fn(), type: jest.fn(), send: jest.fn(), json: jest.fn() };
    res.status.mockReturnValue(res);
    res.type.mockReturnValue(res);
    return res;
  };

  const makeTransaction = () => ({
    tenantId,
    studentId,
    metadata: {
      bookingInfo: { scheduleId, serviceType: 'individual_class', price: 1 },
    },
    save: jest.fn().mockResolvedValue(undefined),
  });

  const runWebhook = async (paidAmount: number) => {
    const transaction = makeTransaction();
    jest.spyOn(TransactionModel, 'findOne').mockResolvedValue(transaction as never);
    jest.spyOn(TenantModel, 'findById').mockResolvedValue({ _id: tenantId } as never);
    jest.spyOn(PaymentModel, 'findOne').mockResolvedValue(null as never);
    jest.spyOn(BookingModel, 'findOne').mockResolvedValue(null as never);
    gateway.validateTransaction.mockResolvedValue({
      status: 'APPROVED',
      externalId: 'ext',
      amount: paidAmount,
      reference: 'REF-1',
    } as never);
    jest.spyOn(PaymentModel.prototype, 'save').mockImplementation(function (this: { amount: number; concept: string }) {
      savedPayments.push({ amount: this.amount, concept: this.concept });
      return Promise.resolve(this) as never;
    });
    await controller.wompiWebhook(
      { body: { data: { transaction: { reference: 'REF-1' } } } } as never,
      buildRes() as never
    );
  };

  beforeEach(() => {
    jest.restoreAllMocks();
    savedPayments = [];
    createBooking = jest
      .spyOn(BookingService.prototype, 'createBooking')
      .mockResolvedValue({ _id: new Types.ObjectId() } as never);
    controller = new PaymentController(gateway as never);
  });

  it('creates the booking with the server price and ignores the client price', async () => {
    jest.spyOn(BookingInfoPriceService.prototype, 'resolvePrice').mockResolvedValue(50000);

    await runWebhook(50000);

    expect(createBooking).toHaveBeenCalledWith(expect.objectContaining({ price: 50000 }));
    expect(savedPayments[0].concept).toBe('Reserva individual_class');
  });

  it('does not create a booking when the paid amount is lower than the server price', async () => {
    jest.spyOn(BookingInfoPriceService.prototype, 'resolvePrice').mockResolvedValue(50000);

    await runWebhook(1000);

    expect(createBooking).not.toHaveBeenCalled();
    expect(savedPayments).toEqual([{ amount: 1000, concept: 'Recarga de Saldo' }]);
  });

  it('falls back to a balance recharge when the server price cannot be resolved', async () => {
    jest.spyOn(BookingInfoPriceService.prototype, 'resolvePrice').mockRejectedValue(new Error('Horario no encontrado'));

    await runWebhook(50000);

    expect(createBooking).not.toHaveBeenCalled();
    expect(savedPayments[0].concept).toBe('Recarga de Saldo');
  });
});
