import { CancelBookingUseCase } from '../../application/use-cases/CancelBookingUseCase';
import {
  BalanceServiceSynchronizer,
  MongoCancellationBookingRepository,
  MongoCancellationPaymentRepository,
  MongoCancellationPolicyRepository,
  MongoCancellationScheduleRepository,
} from '../repositories/MongoCancellationRepositories';
import { createNotificationPort } from './notificationsFactory';

export function createCancelBookingUseCase(): CancelBookingUseCase {
  return new CancelBookingUseCase({
    bookings: new MongoCancellationBookingRepository(),
    payments: new MongoCancellationPaymentRepository(),
    schedules: new MongoCancellationScheduleRepository(),
    policies: new MongoCancellationPolicyRepository(),
    balance: new BalanceServiceSynchronizer(),
    notifications: createNotificationPort(),
  });
}
