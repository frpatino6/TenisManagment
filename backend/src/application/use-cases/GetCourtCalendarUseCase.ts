import {
  CalendarBlockRecord,
  CalendarBookingRecord,
  CalendarCourtRecord,
  CourtCalendarRepository,
} from '../../domain/repositories/CourtCalendarRepository';

const DAY_MS = 24 * 60 * 60 * 1000;

export interface GetCourtCalendarInput {
  tenantId: string;
  date: string;
}

export interface CourtCalendarEntry {
  id: string;
  name: string;
  isActive: boolean;
  reservations: Omit<CalendarBookingRecord, 'courtId'>[];
  blocks: Omit<CalendarBlockRecord, 'courtId'>[];
}

export interface CourtCalendarResult {
  date: string;
  courts: CourtCalendarEntry[];
}

const groupByCourt = <T extends { courtId: string }>(items: T[]): Map<string, Omit<T, 'courtId'>[]> => {
  const groups = new Map<string, Omit<T, 'courtId'>[]>();
  for (const { courtId, ...rest } of items) {
    groups.set(courtId, [...(groups.get(courtId) ?? []), rest]);
  }
  return groups;
};

export class GetCourtCalendarUseCase {
  constructor(private readonly calendar: CourtCalendarRepository) {}

  async execute(input: GetCourtCalendarInput): Promise<CourtCalendarResult> {
    const { tenantId, date } = input;
    const start = new Date(`${date}T00:00:00.000Z`);
    const end = new Date(start.getTime() + DAY_MS);

    const [courts, bookings, blocks]: [CalendarCourtRecord[], CalendarBookingRecord[], CalendarBlockRecord[]] =
      await Promise.all([
        this.calendar.listCourts(tenantId),
        this.calendar.listBookingsInRange(tenantId, start, end),
        this.calendar.listBlocksInRange(tenantId, start, end),
      ]);

    const reservationsByCourt = groupByCourt(bookings);
    const blocksByCourt = groupByCourt(blocks);

    return {
      date,
      courts: courts.map(court => ({
        id: court.id,
        name: court.name,
        isActive: court.isActive,
        reservations: reservationsByCourt.get(court.id) ?? [],
        blocks: blocksByCourt.get(court.id) ?? [],
      })),
    };
  }
}
