import {
  CourtAdminRepository,
  CourtBlockRange,
  CourtBlockRecord,
} from '../../domain/repositories/CourtAdminRepository';
import { CourtLockPort } from '../../domain/repositories/CourtLockPort';
import { CourtBlockConflictError, CourtBlockNotFoundError, CourtNotFoundError } from '../../domain/errors/CourtErrors';

export interface CreateCourtBlockInput {
  tenantId: string;
  courtId: string;
  createdBy: string;
  startTime: Date;
  endTime: Date;
  reason?: string;
}

export class CreateCourtBlockUseCase {
  constructor(
    private readonly courts: CourtAdminRepository,
    private readonly lock: CourtLockPort
  ) {}

  async execute(input: CreateCourtBlockInput): Promise<CourtBlockRecord> {
    const { tenantId, courtId, startTime, endTime } = input;
    if (!(await this.courts.courtExists(tenantId, courtId))) {
      throw new CourtNotFoundError();
    }
    const owner = await this.lock.acquire(courtId);
    try {
      const conflicts = await this.courts.findActiveBookingsInRange(tenantId, courtId, startTime, endTime);
      if (conflicts.length > 0) {
        throw new CourtBlockConflictError(conflicts);
      }
      return await this.courts.createBlock(input);
    } finally {
      await this.lock.release(courtId, owner);
    }
  }
}

export interface ListCourtBlocksInput extends CourtBlockRange {
  tenantId: string;
  courtId: string;
}

export class ListCourtBlocksUseCase {
  constructor(private readonly courts: CourtAdminRepository) {}

  async execute(input: ListCourtBlocksInput): Promise<CourtBlockRecord[]> {
    const { tenantId, courtId, from, to } = input;
    if (!(await this.courts.courtExists(tenantId, courtId))) {
      throw new CourtNotFoundError();
    }
    return this.courts.listBlocks(tenantId, courtId, { from, to });
  }
}

export interface DeleteCourtBlockInput {
  tenantId: string;
  courtId: string;
  blockId: string;
}

export class DeleteCourtBlockUseCase {
  constructor(private readonly courts: CourtAdminRepository) {}

  async execute(input: DeleteCourtBlockInput): Promise<void> {
    const { tenantId, courtId, blockId } = input;
    if (!(await this.courts.deleteBlock(tenantId, courtId, blockId))) {
      throw new CourtBlockNotFoundError();
    }
  }
}
