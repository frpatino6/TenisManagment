import { AuditLog } from '../entities/AuditLog';

export interface AuditLogPage {
  items: AuditLog[];
  total: number;
}

export interface AuditLogRepository {
  create(entry: Omit<AuditLog, 'id' | 'createdAt'>): Promise<AuditLog>;
  list(page: number, limit: number): Promise<AuditLogPage>;
}
