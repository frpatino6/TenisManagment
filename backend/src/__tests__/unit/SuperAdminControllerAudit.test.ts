import { RecordAuditUseCase } from '../../application/use-cases/OwnerPanelUseCases';
/**
 * Spec 011: auditoría al activar/desactivar club, métricas separadas y búsqueda
 */

import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { Request, Response } from 'express';
import { SuperAdminController } from '../../application/controllers/SuperAdminController';
import { TenantService } from '../../application/services/TenantService';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { MoneyReportService } from '../../application/services/MoneyReportService';

jest.mock('../../infrastructure/database/models/TenantModel');
jest.mock('../../infrastructure/database/models/BookingModel');
jest.mock('../../infrastructure/database/models/ScheduleModel');
jest.mock('../../infrastructure/database/models/PaymentModel');
jest.mock('../../infrastructure/database/models/ProfessorTenantModel');
jest.mock('../../infrastructure/database/models/StudentTenantModel');
jest.mock('../../application/services/MoneyReportService');

const TENANT_ID = 'b'.repeat(24);

const buildRes = (): { res: Response; json: jest.Mock } => {
  const json = jest.fn();
  const res = { json, status: jest.fn().mockReturnValue({ json }) } as unknown as Response;
  return { res, json };
};

describe('SuperAdminController spec 011', () => {
  const updateTenant = jest.fn();
  const recordAudit = { execute: jest.fn() };
  let controller: SuperAdminController;

  beforeEach(() => {
    jest.clearAllMocks();
    const service = { updateTenant } as unknown as TenantService;
    controller = new SuperAdminController(service, undefined, recordAudit as unknown as RecordAuditUseCase);
    updateTenant.mockResolvedValue({ _id: { toString: () => TENANT_ID }, name: 'Club', isActive: true });
  });

  const req = { user: { id: 'u1', role: 'super_admin' }, params: { id: TENANT_ID }, query: {} } as unknown as Request;

  it('registra auditoría al activar', async () => {
    await controller.activateTenant(req, buildRes().res);
    expect(recordAudit.execute).toHaveBeenCalledWith('u1', 'tenant.activated', TENANT_ID, { name: 'Club' });
  });

  it('registra auditoría al desactivar', async () => {
    await controller.deactivateTenant(req, buildRes().res);
    expect(recordAudit.execute).toHaveBeenCalledWith('u1', 'tenant.deactivated', TENANT_ID, { name: 'Club' });
  });

  it('devuelve collected y pending (pagos pendientes + devengado) por separado', async () => {
    (TenantModel.countDocuments as jest.Mock).mockResolvedValue(1 as never);
    (MoneyReportService as unknown as jest.Mock).mockImplementation(() => ({
      getCollected: jest.fn().mockResolvedValue({ total: 500 } as never),
      getReceivable: jest.fn().mockResolvedValue({ pending: 120, accrued: 80, total: 200 } as never),
    }));
    const { res, json } = buildRes();
    await controller.getGlobalMetrics(req, res);
    expect(json).toHaveBeenCalledWith(
      expect.objectContaining({ collected: 500, pending: 200, pendingPayments: 120, accrued: 80 })
    );
  });

  it('filtra clubes por nombre con ?search=', async () => {
    const lean = jest.fn().mockResolvedValue([] as never);
    const sort = jest.fn().mockReturnValue({ lean });
    (TenantModel.find as jest.Mock).mockReturnValue({ sort });
    await controller.listTenants({ query: { search: 'Gol.f' } } as unknown as Request, buildRes().res);
    expect(TenantModel.find).toHaveBeenCalledWith({ name: { $regex: 'Gol\\.f', $options: 'i' } });
  });

  it('registra auditoría tenant.deactivated al actualizar isActive a false', async () => {
    updateTenant.mockResolvedValue({ _id: { toString: () => TENANT_ID }, name: 'Club', isActive: false, updatedAt: new Date() });
    const { res, json } = buildRes();
    await controller.updateTenant({ ...req, body: { isActive: false } } as unknown as Request, res);
    expect(recordAudit.execute).toHaveBeenCalledWith('u1', 'tenant.deactivated', TENANT_ID, { name: 'Club' });
    expect(json).toHaveBeenCalledWith(expect.objectContaining({ id: TENANT_ID, isActive: false }));
  });

  it('registra auditoría tenant.activated al actualizar isActive a true', async () => {
    updateTenant.mockResolvedValue({ _id: { toString: () => TENANT_ID }, name: 'Club', isActive: true, updatedAt: new Date() });
    await controller.updateTenant({ ...req, body: { isActive: true } } as unknown as Request, buildRes().res);
    expect(recordAudit.execute).toHaveBeenCalledWith('u1', 'tenant.activated', TENANT_ID, { name: 'Club' });
  });

  it('no registra auditoría en updateTenant si el body no incluye isActive', async () => {
    updateTenant.mockResolvedValue({ _id: { toString: () => TENANT_ID }, name: 'Club', isActive: true, updatedAt: new Date() });
    await controller.updateTenant({ ...req, body: { name: 'Club' } } as unknown as Request, buildRes().res);
    expect(recordAudit.execute).not.toHaveBeenCalled();
  });

  it('activateTenant responde éxito aunque falle recordAudit tras guardar', async () => {
    recordAudit.execute.mockRejectedValueOnce(new Error('audit down') as never);
    const { res, json } = buildRes();
    await controller.activateTenant(req, res);
    expect(res.status).not.toHaveBeenCalledWith(500);
    expect(json).toHaveBeenCalledWith(expect.objectContaining({ id: TENANT_ID, isActive: true }));
  });

  it('deactivateTenant responde éxito aunque falle recordAudit tras guardar', async () => {
    recordAudit.execute.mockRejectedValueOnce(new Error('audit down') as never);
    const { res, json } = buildRes();
    await controller.deactivateTenant(req, res);
    expect(res.status).not.toHaveBeenCalledWith(500);
    expect(json).toHaveBeenCalledWith(expect.objectContaining({ id: TENANT_ID, isActive: true }));
  });

  it('updateTenant responde éxito aunque falle recordAudit tras guardar', async () => {
    recordAudit.execute.mockRejectedValueOnce(new Error('audit down') as never);
    updateTenant.mockResolvedValue({ _id: { toString: () => TENANT_ID }, name: 'Club', isActive: false, updatedAt: new Date() });
    const { res, json } = buildRes();
    await controller.updateTenant({ ...req, body: { isActive: false } } as unknown as Request, res);
    expect(res.status).not.toHaveBeenCalledWith(500);
    expect(json).toHaveBeenCalledWith(expect.objectContaining({ id: TENANT_ID, isActive: false }));
  });
});
