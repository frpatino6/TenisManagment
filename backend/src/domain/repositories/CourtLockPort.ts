export interface CourtLockPort {
  acquire(courtId: string): Promise<string>;
  release(courtId: string, owner: string): Promise<void>;
}
