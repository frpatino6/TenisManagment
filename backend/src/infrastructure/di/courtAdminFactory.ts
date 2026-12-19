import { Types } from 'mongoose';
import { CourtLockService } from '../../application/services/CourtLockService';
import { CourtLockPort } from '../../domain/repositories/CourtLockPort';
import { MongoCourtAdminRepository } from '../repositories/MongoCourtAdminRepository';
import { DeleteCourtUseCase } from '../../application/use-cases/DeleteCourtUseCase';
import {
  CreateCourtBlockUseCase,
  DeleteCourtBlockUseCase,
  ListCourtBlocksUseCase,
} from '../../application/use-cases/CourtBlockUseCases';
import { GetCourtCalendarUseCase } from '../../application/use-cases/GetCourtCalendarUseCase';

export interface CourtAdminUseCases {
  deleteCourt: DeleteCourtUseCase;
  createBlock: CreateCourtBlockUseCase;
  listBlocks: ListCourtBlocksUseCase;
  deleteBlock: DeleteCourtBlockUseCase;
  getCalendar: GetCourtCalendarUseCase;
}

export function createCourtLockPort(service: CourtLockService = new CourtLockService()): CourtLockPort {
  return {
    acquire: courtId => service.acquire(new Types.ObjectId(courtId)),
    release: (courtId, owner) => service.release(new Types.ObjectId(courtId), owner),
  };
}

export function createCourtAdminUseCases(): CourtAdminUseCases {
  const repository = new MongoCourtAdminRepository();
  const lock = createCourtLockPort();
  return {
    deleteCourt: new DeleteCourtUseCase(repository, lock),
    createBlock: new CreateCourtBlockUseCase(repository, lock),
    listBlocks: new ListCourtBlocksUseCase(repository),
    deleteBlock: new DeleteCourtBlockUseCase(repository),
    getCalendar: new GetCourtCalendarUseCase(repository),
  };
}
