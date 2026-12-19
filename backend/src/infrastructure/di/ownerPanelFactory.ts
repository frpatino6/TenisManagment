import { MongoAuditLogRepository } from '../repositories/MongoAuditLogRepository';
import { MongoLeadManagementRepository } from '../repositories/MongoLeadManagementRepository';
import {
  ListAuditLogsUseCase,
  ListLeadsUseCase,
  RecordAuditUseCase,
  UpdateLeadStatusUseCase,
} from '../../application/use-cases/OwnerPanelUseCases';

export interface OwnerPanelUseCases {
  listLeads: ListLeadsUseCase;
  updateLeadStatus: UpdateLeadStatusUseCase;
  listAudit: ListAuditLogsUseCase;
  recordAudit: RecordAuditUseCase;
}

export function createOwnerPanelUseCases(): OwnerPanelUseCases {
  const audit = new MongoAuditLogRepository();
  const leads = new MongoLeadManagementRepository();
  return {
    listLeads: new ListLeadsUseCase(leads),
    updateLeadStatus: new UpdateLeadStatusUseCase(leads),
    listAudit: new ListAuditLogsUseCase(audit),
    recordAudit: new RecordAuditUseCase(audit),
  };
}
