import { Types } from 'mongoose';
import {
  CalendarBlockRecord,
  CalendarBookingRecord,
  CalendarCourtRecord,
  CourtCalendarRepository,
} from '../../domain/repositories/CourtCalendarRepository';
import { CourtAdminRepository, CourtBlockRange, CourtBlockRecord, NewCourtBlock } from '../../domain/repositories/CourtAdminRepository';
import { CourtBlockConflict } from '../../domain/errors/CourtErrors';
import { CourtModel } from '../database/models/CourtModel';
import { BookingModel } from '../database/models/BookingModel';
import { StudentModel } from '../database/models/StudentModel';
import { CourtBlockModel, CourtBlockDocument } from '../database/models/CourtBlockModel';

const ACTIVE_STATUSES = ['pending', 'confirmed'];
const LEGACY_DURATION_MS = 60 * 60 * 1000;

const overlapFilter = (start: Date, end: Date) => [
  { bookingDate: { $lt: end }, endTime: { $gt: start } },
  { endTime: { $exists: false }, bookingDate: { $lt: end, $gt: new Date(start.getTime() - LEGACY_DURATION_MS) } },
];

const toRecord = (doc: CourtBlockDocument): CourtBlockRecord => ({
  id: doc._id.toString(),
  tenantId: doc.tenantId.toString(),
  courtId: doc.courtId.toString(),
  startTime: doc.startTime,
  endTime: doc.endTime,
  reason: doc.reason,
  createdBy: doc.createdBy.toString(),
  createdAt: doc.createdAt,
});

export class MongoCourtAdminRepository implements CourtAdminRepository, CourtCalendarRepository {
  async courtExists(tenantId: string, courtId: string): Promise<boolean> {
    const court = await CourtModel.exists({ _id: new Types.ObjectId(courtId), tenantId: new Types.ObjectId(tenantId) });
    return court !== null;
  }

  async hasActiveBookingsFrom(tenantId: string, courtId: string, from: Date): Promise<boolean> {
    const booking = await BookingModel.exists({
      tenantId: new Types.ObjectId(tenantId),
      courtId: new Types.ObjectId(courtId),
      status: { $in: ACTIVE_STATUSES },
      $or: [
        { bookingDate: { $gte: from } },
        { endTime: { $gt: from } },
        { endTime: { $exists: false }, bookingDate: { $gt: new Date(from.getTime() - LEGACY_DURATION_MS) } },
      ],
    });
    return booking !== null;
  }

  async deleteCourt(tenantId: string, courtId: string): Promise<boolean> {
    const deleted = await CourtModel.findOneAndDelete({
      _id: new Types.ObjectId(courtId),
      tenantId: new Types.ObjectId(tenantId),
    });
    return deleted !== null;
  }

  async findActiveBookingsInRange(tenantId: string, courtId: string, start: Date, end: Date): Promise<CourtBlockConflict[]> {
    const bookings = await BookingModel.find({
      tenantId: new Types.ObjectId(tenantId),
      courtId: new Types.ObjectId(courtId),
      status: { $in: ACTIVE_STATUSES },
      $or: overlapFilter(start, end),
    }).lean();

    const overlapping = bookings.flatMap(booking => {
      const bookingStart = booking.bookingDate;
      if (!bookingStart) return [];
      const bookingEnd = booking.endTime ?? new Date(bookingStart.getTime() + LEGACY_DURATION_MS);
      return bookingStart < end && bookingEnd > start
        ? [{ id: booking._id.toString(), studentId: booking.studentId.toString(), date: bookingStart }]
        : [];
    });

    const students = await StudentModel.find({ _id: { $in: overlapping.map(b => b.studentId) } }).select('name').lean();
    const names = new Map(students.map(s => [s._id.toString(), s.name]));

    return overlapping.map(item => ({
      bookingId: item.id,
      date: item.date,
      studentName: names.get(item.studentId) ?? 'Estudiante',
    }));
  }

  async createBlock(block: NewCourtBlock): Promise<CourtBlockRecord> {
    const doc = await CourtBlockModel.create({
      tenantId: new Types.ObjectId(block.tenantId),
      courtId: new Types.ObjectId(block.courtId),
      startTime: block.startTime,
      endTime: block.endTime,
      reason: block.reason,
      createdBy: new Types.ObjectId(block.createdBy),
    });
    return toRecord(doc);
  }

  async listBlocks(tenantId: string, courtId: string, range: CourtBlockRange): Promise<CourtBlockRecord[]> {
    const filter: Record<string, unknown> = {
      tenantId: new Types.ObjectId(tenantId),
      courtId: new Types.ObjectId(courtId),
    };
    if (range.from) filter.endTime = { $gt: range.from };
    if (range.to) filter.startTime = { $lt: range.to };
    const docs = await CourtBlockModel.find(filter).sort({ startTime: 1 });
    return docs.map(toRecord);
  }

  async deleteBlock(tenantId: string, courtId: string, blockId: string): Promise<boolean> {
    const deleted = await CourtBlockModel.findOneAndDelete({
      _id: new Types.ObjectId(blockId),
      tenantId: new Types.ObjectId(tenantId),
      courtId: new Types.ObjectId(courtId),
    });
    return deleted !== null;
  }

  async listCourts(tenantId: string): Promise<CalendarCourtRecord[]> {
    const courts = await CourtModel.find({ tenantId: new Types.ObjectId(tenantId) }).sort({ name: 1 }).lean();
    return courts.map(court => ({ id: court._id.toString(), name: court.name, isActive: court.isActive }));
  }

  async listBookingsInRange(tenantId: string, start: Date, end: Date): Promise<CalendarBookingRecord[]> {
    const bookings = await BookingModel.find({
      tenantId: new Types.ObjectId(tenantId),
      courtId: { $exists: true, $ne: null },
      status: { $ne: 'cancelled' },
      $or: overlapFilter(start, end),
    })
      .sort({ bookingDate: 1 })
      .lean();

    const overlapping = bookings.flatMap(booking => {
      const bookingStart = booking.bookingDate;
      if (!bookingStart || !booking.courtId) return [];
      const bookingEnd = booking.endTime ?? new Date(bookingStart.getTime() + LEGACY_DURATION_MS);
      return bookingStart < end && bookingEnd > start
        ? [{ booking, courtId: booking.courtId.toString(), startTime: bookingStart, endTime: bookingEnd }]
        : [];
    });

    const students = await StudentModel.find({ _id: { $in: overlapping.map(item => item.booking.studentId) } })
      .select('name')
      .lean();
    const names = new Map(students.map(student => [student._id.toString(), student.name]));

    return overlapping.map(({ booking, courtId, startTime, endTime }) => ({
      id: booking._id.toString(),
      courtId,
      startTime,
      endTime,
      status: booking.status,
      studentName: names.get(booking.studentId.toString()) ?? 'Estudiante',
      type: booking.serviceType,
    }));
  }

  async listBlocksInRange(tenantId: string, start: Date, end: Date): Promise<CalendarBlockRecord[]> {
    const blocks = await CourtBlockModel.find({
      tenantId: new Types.ObjectId(tenantId),
      startTime: { $lt: end },
      endTime: { $gt: start },
    })
      .sort({ startTime: 1 })
      .lean();
    return blocks.map(block => ({
      id: block._id.toString(),
      courtId: block.courtId.toString(),
      startTime: block.startTime,
      endTime: block.endTime,
      reason: block.reason,
    }));
  }
}
