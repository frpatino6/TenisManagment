import { CourtAdminRepository } from '../../domain/repositories/CourtAdminRepository';
import { CourtLockPort } from '../../domain/repositories/CourtLockPort';
import { CourtHasFutureBookingsError, CourtNotFoundError } from '../../domain/errors/CourtErrors';

export interface DeleteCourtInput {
  tenantId: string;
  courtId: string;
  now?: Date;
}

export class DeleteCourtUseCase {
  constructor(
    private readonly courts: CourtAdminRepository,
    private readonly lock: CourtLockPort
  ) {}

  async execute(input: DeleteCourtInput): Promise<void> {
    const { tenantId, courtId, now = new Date() } = input;
    if (!(await this.courts.courtExists(tenantId, courtId))) {
      throw new CourtNotFoundError();
    }
    const owner = await this.lock.acquire(courtId);
    try {
      if (await this.courts.hasActiveBookingsFrom(tenantId, courtId, now)) {
        throw new CourtHasFutureBookingsError();
      }
      if (!(await this.courts.deleteCourt(tenantId, courtId))) {
        throw new CourtNotFoundError();
      }
    } finally {
      await this.lock.release(courtId, owner);
    }
  }
}
