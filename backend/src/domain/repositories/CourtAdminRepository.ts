import { CourtBlockConflict } from '../errors/CourtErrors';

export interface CourtBlockRecord {
  id: string;
  tenantId: string;
  courtId: string;
  startTime: Date;
  endTime: Date;
  reason?: string;
  createdBy: string;
  createdAt?: Date;
}

export interface NewCourtBlock {
  tenantId: string;
  courtId: string;
  startTime: Date;
  endTime: Date;
  reason?: string;
  createdBy: string;
}

export interface CourtBlockRange {
  from?: Date;
  to?: Date;
}

export interface CourtAdminRepository {
  courtExists(tenantId: string, courtId: string): Promise<boolean>;
  hasActiveBookingsFrom(tenantId: string, courtId: string, from: Date): Promise<boolean>;
  deleteCourt(tenantId: string, courtId: string): Promise<boolean>;
  findActiveBookingsInRange(tenantId: string, courtId: string, start: Date, end: Date): Promise<CourtBlockConflict[]>;
  createBlock(block: NewCourtBlock): Promise<CourtBlockRecord>;
  listBlocks(tenantId: string, courtId: string, range: CourtBlockRange): Promise<CourtBlockRecord[]>;
  deleteBlock(tenantId: string, courtId: string, blockId: string): Promise<boolean>;
}
