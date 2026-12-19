import { Lead, LeadStatus } from '../../domain/entities/Lead';
import { AuditAction, AuditLog } from '../../domain/entities/AuditLog';
import { AuditLogRepository } from '../../domain/repositories/AuditLogRepository';
import { LeadManagementRepository } from '../../domain/repositories/LeadManagementRepository';

export interface PageResult<T> {
  items: T[];
  total: number;
  page: number;
  limit: number;
}

export class LeadNotFoundError extends Error {
  constructor() {
    super('Prospecto no encontrado');
    this.name = 'LeadNotFoundError';
  }
}

export class ListLeadsUseCase {
  constructor(private readonly leads: LeadManagementRepository) {}

  async execute(status: LeadStatus | undefined, page: number, limit: number): Promise<PageResult<Lead>> {
    const result = await this.leads.list(status, page, limit);
    return { ...result, page, limit };
  }
}

export class UpdateLeadStatusUseCase {
  constructor(private readonly leads: LeadManagementRepository) {}

  async execute(id: string, status: LeadStatus): Promise<Lead> {
    const lead = await this.leads.updateStatus(id, status);
    if (!lead) {
      throw new LeadNotFoundError();
    }
    return lead;
  }
}

export class ListAuditLogsUseCase {
  constructor(private readonly audit: AuditLogRepository) {}

  async execute(page: number, limit: number): Promise<PageResult<AuditLog>> {
    const result = await this.audit.list(page, limit);
    return { ...result, page, limit };
  }
}

export class RecordAuditUseCase {
  constructor(private readonly audit: AuditLogRepository) {}

  async execute(
    actorId: string,
    action: AuditAction,
    targetId: string,
    meta: Record<string, unknown> = {},
  ): Promise<AuditLog> {
    return this.audit.create({ actorId, action, targetType: 'tenant', targetId, meta });
  }
}
