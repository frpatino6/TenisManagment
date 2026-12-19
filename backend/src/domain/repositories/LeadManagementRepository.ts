import { Lead, LeadStatus } from '../entities/Lead';

export interface LeadPage {
  items: Lead[];
  total: number;
}

export interface LeadManagementRepository {
  list(status: LeadStatus | undefined, page: number, limit: number): Promise<LeadPage>;
  updateStatus(id: string, status: LeadStatus): Promise<Lead | null>;
}
