/**
 * Spec 011: casos de uso del panel del dueño (prospectos y auditoría)
 */

import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import {
  LeadNotFoundError,
  ListAuditLogsUseCase,
  ListLeadsUseCase,
  RecordAuditUseCase,
  UpdateLeadStatusUseCase,
} from '../../application/use-cases/OwnerPanelUseCases';
import { AuditLogRepository } from '../../domain/repositories/AuditLogRepository';
import { LeadManagementRepository } from '../../domain/repositories/LeadManagementRepository';
import { Lead } from '../../domain/entities/Lead';

const lead: Lead = {
  id: 'l1',
  clubName: 'Club',
  contactName: 'Ana',
  email: 'a@b.com',
  phone: '1',
  status: 'contactado',
};

describe('OwnerPanelUseCases', () => {
  let leads: jest.Mocked<LeadManagementRepository>;
  let audit: jest.Mocked<AuditLogRepository>;

  beforeEach(() => {
    leads = { list: jest.fn(), updateStatus: jest.fn() };
    audit = { create: jest.fn(), list: jest.fn() };
  });

  describe('ListLeadsUseCase', () => {
    it('devuelve la página con filtro de estado', async () => {
      leads.list.mockResolvedValue({ items: [lead], total: 1 });
      const result = await new ListLeadsUseCase(leads).execute('nuevo', 2, 20);
      expect(leads.list).toHaveBeenCalledWith('nuevo', 2, 20);
      expect(result).toEqual({ items: [lead], total: 1, page: 2, limit: 20 });
    });
  });

  describe('UpdateLeadStatusUseCase', () => {
    it('cambia el estado del prospecto', async () => {
      leads.updateStatus.mockResolvedValue(lead);
      const result = await new UpdateLeadStatusUseCase(leads).execute('l1', 'contactado');
      expect(leads.updateStatus).toHaveBeenCalledWith('l1', 'contactado');
      expect(result.status).toBe('contactado');
    });

    it('lanza LeadNotFoundError si no existe', async () => {
      leads.updateStatus.mockResolvedValue(null);
      await expect(new UpdateLeadStatusUseCase(leads).execute('x', 'descartado')).rejects.toBeInstanceOf(
        LeadNotFoundError,
      );
    });
  });

  describe('ListAuditLogsUseCase', () => {
    it('devuelve la página de auditoría', async () => {
      audit.list.mockResolvedValue({ items: [], total: 0 });
      const result = await new ListAuditLogsUseCase(audit).execute(1, 20);
      expect(result).toEqual({ items: [], total: 0, page: 1, limit: 20 });
    });
  });

  describe('RecordAuditUseCase', () => {
    it('registra quién, acción y club', async () => {
      audit.create.mockResolvedValue({
        id: 'a1',
        actorId: 'u1',
        action: 'tenant.deactivated',
        targetType: 'tenant',
        targetId: 't1',
        meta: {},
        createdAt: new Date(),
      });
      await new RecordAuditUseCase(audit).execute('u1', 'tenant.deactivated', 't1', { name: 'C' });
      expect(audit.create).toHaveBeenCalledWith({
        actorId: 'u1',
        action: 'tenant.deactivated',
        targetType: 'tenant',
        targetId: 't1',
        meta: { name: 'C' },
      });
    });
  });
});
