import { randomUUID } from 'crypto';
import { Types } from 'mongoose';
import { CourtLockModel } from '../../infrastructure/database/models/CourtLockModel';
import { BookingConflictError } from '../../domain/errors/BookingErrors';

const DUPLICATE_KEY_CODE = 11000;
const LOCK_TTL_MS = 10000;
const MAX_ATTEMPTS = 40;
const RETRY_DELAY_MS = 50;

const wait = (ms: number): Promise<void> => new Promise(resolve => setTimeout(resolve, ms));

const isDuplicateKeyError = (error: unknown): boolean =>
    typeof error === 'object' && error !== null && (error as { code?: number }).code === DUPLICATE_KEY_CODE;

/**
 * Serializes court bookings with one lock document per court (unique courtId).
 * Acquiring does findOneAndUpdate with upsert over an absent or expired lock; a held lock
 * raises a duplicate key error and the acquire is retried. Works on any MongoDB, no transactions.
 */
export class CourtLockService {
    async acquire(courtId: Types.ObjectId): Promise<string> {
        const owner = randomUUID();
        for (let attempt = 0; attempt < MAX_ATTEMPTS; attempt++) {
            const now = new Date();
            try {
                await CourtLockModel.findOneAndUpdate(
                    { courtId, expiresAt: { $lte: now } },
                    { $set: { owner, expiresAt: new Date(now.getTime() + LOCK_TTL_MS) } },
                    { upsert: true, new: true }
                );
                return owner;
            } catch (error) {
                if (!isDuplicateKeyError(error)) {
                    throw error;
                }
                await wait(RETRY_DELAY_MS);
            }
        }
        throw new BookingConflictError('La cancha está siendo reservada, intenta de nuevo');
    }

    async release(courtId: Types.ObjectId, owner: string): Promise<void> {
        await CourtLockModel.updateOne({ courtId, owner }, { $set: { expiresAt: new Date(0) } });
    }
}
