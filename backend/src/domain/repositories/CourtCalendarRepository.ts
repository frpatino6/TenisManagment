export interface CalendarCourtRecord {
  id: string;
  name: string;
  isActive: boolean;
}

export interface CalendarBookingRecord {
  id: string;
  courtId: string;
  startTime: Date;
  endTime: Date;
  status: string;
  studentName: string;
  type: string;
}

export interface CalendarBlockRecord {
  id: string;
  courtId: string;
  startTime: Date;
  endTime: Date;
  reason?: string;
}

export interface CourtCalendarRepository {
  listCourts(tenantId: string): Promise<CalendarCourtRecord[]>;
  listBookingsInRange(tenantId: string, start: Date, end: Date): Promise<CalendarBookingRecord[]>;
  listBlocksInRange(tenantId: string, start: Date, end: Date): Promise<CalendarBlockRecord[]>;
}
