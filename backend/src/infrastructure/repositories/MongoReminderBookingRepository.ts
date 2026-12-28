import { Types } from 'mongoose';
import { BookingDocument, BookingModel } from '../database/models/BookingModel';
import {
  ReminderBookingData,
  ReminderBookingRepository,
} from '../../domain/repositories/ReminderBookingRepository';

interface ReminderBookingRow extends BookingDocument {
  resolvedStart?: Date;
}

/**
 * En clases `bookingDate` es la fecha del día (inicio del rango), así que el
 * inicio real del slot viene de `schedule.startTime`, igual que
 * `CancelBookingUseCase.resolveStartsAt`; sin horario resoluble se cae a
 * `bookingDate` (alquileres y reservas sin schedule).
 */
function toReminderBooking(doc: ReminderBookingRow): ReminderBookingData | null {
  const startsAt = doc.resolvedStart ?? doc.bookingDate;
  if (!startsAt) return null;
  return {
    id: doc._id.toString(),
    tenantId: doc.tenantId.toString(),
    studentId: doc.studentId.toString(),
    professorId: doc.professorId?.toString(),
    courtId: doc.courtId?.toString(),
    serviceType: doc.serviceType,
    price: doc.price,
    startsAt,
  };
}

export class MongoReminderBookingRepository implements ReminderBookingRepository {
  async findDueForReminder(
    windowStart: Date,
    windowEnd: Date,
    limit: number,
  ): Promise<ReminderBookingData[]> {
    const rows = await BookingModel.aggregate<ReminderBookingRow>([
      { $match: { status: 'confirmed', reminderSentAt: null } },
      {
        $lookup: {
          from: 'schedules',
          localField: 'scheduleId',
          foreignField: '_id',
          as: 'schedule',
        },
      },
      {
        $addFields: {
          resolvedStart: {
            $cond: {
              if: {
                $and: [
                  { $ne: ['$serviceType', 'court_rental'] },
                  { $gt: [{ $size: '$schedule' }, 0] },
                ],
              },
              then: { $arrayElemAt: ['$schedule.startTime', 0] },
              else: '$bookingDate',
            },
          },
        },
      },
      { $match: { resolvedStart: { $gte: windowStart, $lte: windowEnd } } },
      { $sort: { resolvedStart: 1 } },
      { $limit: limit },
    ]);
    return rows
      .map(toReminderBooking)
      .filter((booking): booking is ReminderBookingData => booking !== null);
  }

  async claimForReminder(bookingId: string, claimedAt: Date): Promise<boolean> {
    const claimed = await BookingModel.findOneAndUpdate(
      {
        _id: new Types.ObjectId(bookingId),
        status: 'confirmed',
        reminderSentAt: null,
      },
      { $set: { reminderSentAt: claimedAt } },
      { new: true },
    );
    return claimed !== null;
  }
}
