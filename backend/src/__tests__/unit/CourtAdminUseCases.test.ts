/**
 * Spec 007: borrado seguro de cancha y bloqueos (casos de uso con repositorio mockeado).
 */
import { beforeEach, describe, expect, it, jest } from '@jest/globals';
import { CourtAdminRepository } from '../../domain/repositories/CourtAdminRepository';
import { CourtLockPort } from '../../domain/repositories/CourtLockPort';
import { BookingConflictError } from '../../domain/errors/BookingErrors';
import { DeleteCourtUseCase } from '../../application/use-cases/DeleteCourtUseCase';
import {
  CreateCourtBlockUseCase,
  DeleteCourtBlockUseCase,
  ListCourtBlocksUseCase,
} from '../../application/use-cases/CourtBlockUseCases';
import {
  CourtBlockConflictError,
  CourtBlockNotFoundError,
  CourtHasFutureBookingsError,
  CourtNotFoundError,
} from '../../domain/errors/CourtErrors';

const buildRepo = (): jest.Mocked<CourtAdminRepository> => ({
  courtExists: jest.fn<CourtAdminRepository['courtExists']>().mockResolvedValue(true),
  hasActiveBookingsFrom: jest.fn<CourtAdminRepository['hasActiveBookingsFrom']>().mockResolvedValue(false),
  deleteCourt: jest.fn<CourtAdminRepository['deleteCourt']>().mockResolvedValue(true),
  findActiveBookingsInRange: jest.fn<CourtAdminRepository['findActiveBookingsInRange']>().mockResolvedValue([]),
  createBlock: jest.fn<CourtAdminRepository['createBlock']>().mockImplementation(async block => ({ id: 'b1', ...block })),
  listBlocks: jest.fn<CourtAdminRepository['listBlocks']>().mockResolvedValue([]),
  deleteBlock: jest.fn<CourtAdminRepository['deleteBlock']>().mockResolvedValue(true),
});

const buildLock = (): jest.Mocked<CourtLockPort> => ({
  acquire: jest.fn<CourtLockPort['acquire']>().mockResolvedValue('owner-1'),
  release: jest.fn<CourtLockPort['release']>().mockResolvedValue(undefined),
});

describe('DeleteCourtUseCase', () => {
  let repo: jest.Mocked<CourtAdminRepository>;
  let lock: jest.Mocked<CourtLockPort>;
  const now = new Date('2030-01-01T10:00:00Z');

  beforeEach(() => {
    repo = buildRepo();
    lock = buildLock();
  });

  it('elimina la cancha cuando no hay reservas futuras', async () => {
    await new DeleteCourtUseCase(repo, lock).execute({ tenantId: 't1', courtId: 'c1', now });
    expect(repo.hasActiveBookingsFrom).toHaveBeenCalledWith('t1', 'c1', now);
    expect(repo.deleteCourt).toHaveBeenCalledWith('t1', 'c1');
  });

  it('rechaza con 409 si hay reservas futuras y no borra', async () => {
    repo.hasActiveBookingsFrom.mockResolvedValue(true);
    const promise = new DeleteCourtUseCase(repo, lock).execute({ tenantId: 't1', courtId: 'c1', now });
    await expect(promise).rejects.toBeInstanceOf(CourtHasFutureBookingsError);
    await expect(promise).rejects.toMatchObject({ httpStatus: 409 });
    expect(repo.deleteCourt).not.toHaveBeenCalled();
  });

  it('lanza no encontrada si la cancha no existe en el tenant', async () => {
    repo.courtExists.mockResolvedValue(false);
    await expect(new DeleteCourtUseCase(repo, lock).execute({ tenantId: 't1', courtId: 'c1' })).rejects.toBeInstanceOf(CourtNotFoundError);
    expect(repo.deleteCourt).not.toHaveBeenCalled();
  });

  it('toma y libera el lock de la cancha alrededor de comprobar y borrar', async () => {
    await new DeleteCourtUseCase(repo, lock).execute({ tenantId: 't1', courtId: 'c1', now });
    expect(lock.acquire).toHaveBeenCalledWith('c1');
    expect(lock.release).toHaveBeenCalledWith('c1', 'owner-1');
  });

  it('libera el lock aunque haya reservas futuras', async () => {
    repo.hasActiveBookingsFrom.mockResolvedValue(true);
    await expect(new DeleteCourtUseCase(repo, lock).execute({ tenantId: 't1', courtId: 'c1', now })).rejects.toBeInstanceOf(CourtHasFutureBookingsError);
    expect(lock.release).toHaveBeenCalledWith('c1', 'owner-1');
  });

  it('propaga 409 y no borra si no se obtiene el lock', async () => {
    lock.acquire.mockRejectedValue(new BookingConflictError());
    await expect(new DeleteCourtUseCase(repo, lock).execute({ tenantId: 't1', courtId: 'c1', now })).rejects.toMatchObject({ httpStatus: 409 });
    expect(repo.deleteCourt).not.toHaveBeenCalled();
    expect(lock.release).not.toHaveBeenCalled();
  });

  it('lanza no encontrada si el borrado no elimina nada', async () => {
    repo.deleteCourt.mockResolvedValue(false);
    await expect(new DeleteCourtUseCase(repo, lock).execute({ tenantId: 't1', courtId: 'c1' })).rejects.toBeInstanceOf(CourtNotFoundError);
  });
});

describe('Court block use cases', () => {
  let repo: jest.Mocked<CourtAdminRepository>;
  let lock: jest.Mocked<CourtLockPort>;
  const input = {
    tenantId: 't1',
    courtId: 'c1',
    createdBy: 'u1',
    startTime: new Date('2030-01-01T10:00:00Z'),
    endTime: new Date('2030-01-01T12:00:00Z'),
    reason: 'Mantenimiento',
  };

  beforeEach(() => {
    repo = buildRepo();
    lock = buildLock();
  });

  it('crea el bloqueo con el tenant del contexto', async () => {
    const block = await new CreateCourtBlockUseCase(repo, lock).execute(input);
    expect(block.tenantId).toBe('t1');
    expect(repo.createBlock).toHaveBeenCalledWith(input);
  });

  it('responde conflicto con la lista de reservas y no crea el bloqueo', async () => {
    const conflicts = [{ bookingId: 'bk1', date: input.startTime, studentName: 'Ana' }];
    repo.findActiveBookingsInRange.mockResolvedValue(conflicts);
    const promise = new CreateCourtBlockUseCase(repo, lock).execute(input);
    await expect(promise).rejects.toBeInstanceOf(CourtBlockConflictError);
    await expect(promise).rejects.toMatchObject({ conflicts, httpStatus: 409 });
    expect(repo.createBlock).not.toHaveBeenCalled();
  });

  it('toma y libera el lock de la cancha alrededor de comprobar y crear', async () => {
    await new CreateCourtBlockUseCase(repo, lock).execute(input);
    expect(lock.acquire).toHaveBeenCalledWith('c1');
    expect(lock.release).toHaveBeenCalledWith('c1', 'owner-1');
  });

  it('libera el lock cuando hay conflicto', async () => {
    repo.findActiveBookingsInRange.mockResolvedValue([{ bookingId: 'bk1', date: input.startTime, studentName: 'Ana' }]);
    await expect(new CreateCourtBlockUseCase(repo, lock).execute(input)).rejects.toBeInstanceOf(CourtBlockConflictError);
    expect(lock.release).toHaveBeenCalledWith('c1', 'owner-1');
  });

  it('propaga 409 y no crea el bloqueo si no se obtiene el lock', async () => {
    lock.acquire.mockRejectedValue(new BookingConflictError());
    await expect(new CreateCourtBlockUseCase(repo, lock).execute(input)).rejects.toMatchObject({ httpStatus: 409 });
    expect(repo.createBlock).not.toHaveBeenCalled();
    expect(lock.release).not.toHaveBeenCalled();
  });

  it('no crea bloqueo si la cancha no es del tenant', async () => {
    repo.courtExists.mockResolvedValue(false);
    await expect(new CreateCourtBlockUseCase(repo, lock).execute(input)).rejects.toBeInstanceOf(CourtNotFoundError);
    expect(repo.createBlock).not.toHaveBeenCalled();
  });

  it('lista bloqueos con filtro from/to', async () => {
    const from = new Date('2030-01-01T00:00:00Z');
    await new ListCourtBlocksUseCase(repo).execute({ tenantId: 't1', courtId: 'c1', from });
    expect(repo.listBlocks).toHaveBeenCalledWith('t1', 'c1', { from, to: undefined });
  });

  it('listar falla si la cancha no es del tenant', async () => {
    repo.courtExists.mockResolvedValue(false);
    await expect(new ListCourtBlocksUseCase(repo).execute({ tenantId: 't1', courtId: 'c1' })).rejects.toBeInstanceOf(CourtNotFoundError);
  });

  it('elimina un bloqueo del tenant y cancha', async () => {
    await new DeleteCourtBlockUseCase(repo).execute({ tenantId: 't1', courtId: 'c1', blockId: 'b1' });
    expect(repo.deleteBlock).toHaveBeenCalledWith('t1', 'c1', 'b1');
  });

  it('eliminar falla si el bloqueo no existe', async () => {
    repo.deleteBlock.mockResolvedValue(false);
    await expect(
      new DeleteCourtBlockUseCase(repo).execute({ tenantId: 't1', courtId: 'c1', blockId: 'b1' })
    ).rejects.toBeInstanceOf(CourtBlockNotFoundError);
  });
});
