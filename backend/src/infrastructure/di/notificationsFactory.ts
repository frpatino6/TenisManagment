import { NotifyExpiredMatchesUseCase } from '../../application/use-cases/NotifyExpiredMatchesUseCase';
import { SendRemindersUseCase } from '../../application/use-cases/SendRemindersUseCase';
import { NotificationPort } from '../../domain/services/NotificationPort';
import { MongoMatchRepository } from '../repositories/MongoMatchRepository';
import { MongoReminderBookingRepository } from '../repositories/MongoReminderBookingRepository';
import { EmailNotificationAdapter } from '../services/EmailNotificationAdapter';
import { EmailService } from '../services/EmailService';

export function createNotificationPort(): NotificationPort {
  return new EmailNotificationAdapter(new EmailService());
}

export function createSendRemindersUseCase(): SendRemindersUseCase {
  return new SendRemindersUseCase({
    bookings: new MongoReminderBookingRepository(),
    notifications: createNotificationPort(),
  });
}

export function createNotifyExpiredMatchesUseCase(): NotifyExpiredMatchesUseCase {
  return new NotifyExpiredMatchesUseCase({
    matches: new MongoMatchRepository(),
    notifications: createNotificationPort(),
  });
}
