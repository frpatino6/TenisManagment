/**
 * Spec 011: controlador del panel del dueño, permisos y rutas de auditoría
 */

import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { Request, Response, NextFunction, Router } from 'express';
import { OwnerPanelController } from '../../application/controllers/OwnerPanelController';
import { requireSuperAdmin } from '../../application/middleware/auth';
import { LeadNotFoundError } from '../../application/use-cases/OwnerPanelUseCases';
import adminRouter from '../../presentation/routes/admin';

const ID = 'a'.repeat(24);

const buildRes = (): { res: Response; status: jest.Mock; json: jest.Mock } => {
  const json = jest.fn();
  const status = jest.fn().mockReturnValue({ json });
  const res = { status, json } as unknown as Response;
  return { res, status, json };
};

describe('OwnerPanelController', () => {
  const listLeads = { execute: jest.fn() };
  const updateLeadStatus = { execute: jest.fn() };
  const listAudit = { execute: jest.fn() };
  let controller: OwnerPanelController;

  beforeEach(() => {
    jest.clearAllMocks();
    controller = new OwnerPanelController({
      listLeads,
      updateLeadStatus,
      listAudit,
    } as never);
  });

  describe('requireSuperAdmin', () => {
    it('responde 403 si el rol no es super_admin', () => {
      const { res, status } = buildRes();
      const next = jest.fn() as unknown as NextFunction;
      requireSuperAdmin({ user: { id: 'u', role: 'tenant_admin' } } as unknown as Request, res, next);
      expect(status).toHaveBeenCalledWith(403);
      expect(next).not.toHaveBeenCalled();
    });
  });

  describe('listLeads', () => {
    it('devuelve { success, data } y pagina', async () => {
      listLeads.execute.mockResolvedValue({ items: [], total: 0, page: 2, limit: 20 });
      const { res, json } = buildRes();
      await controller.listLeads({ query: { status: 'nuevo', page: '2' } } as unknown as Request, res);
      expect(listLeads.execute).toHaveBeenCalledWith('nuevo', 2, 20);
      expect(json).toHaveBeenCalledWith({ success: true, data: { items: [], total: 0, page: 2, limit: 20 } });
    });

    it('rechaza un estado inválido con 400', async () => {
      const { res, status } = buildRes();
      await controller.listLeads({ query: { status: 'otro' } } as unknown as Request, res);
      expect(status).toHaveBeenCalledWith(400);
    });
  });

  describe('updateLeadStatus', () => {
    it('cambia el estado del prospecto', async () => {
      updateLeadStatus.execute.mockResolvedValue({ id: ID, status: 'contactado' });
      const { res, json } = buildRes();
      await controller.updateLeadStatus(
        { params: { id: ID }, body: { status: 'contactado' } } as unknown as Request,
        res,
      );
      expect(updateLeadStatus.execute).toHaveBeenCalledWith(ID, 'contactado');
      expect(json).toHaveBeenCalledWith({ success: true, data: { id: ID, status: 'contactado' } });
    });

    it('Zod rechaza un estado inválido', async () => {
      const { res, status } = buildRes();
      await controller.updateLeadStatus(
        { params: { id: ID }, body: { status: 'borrado' } } as unknown as Request,
        res,
      );
      expect(status).toHaveBeenCalledWith(400);
      expect(updateLeadStatus.execute).not.toHaveBeenCalled();
    });

    it('responde 404 si el prospecto no existe', async () => {
      updateLeadStatus.execute.mockRejectedValue(new LeadNotFoundError());
      const { res, status } = buildRes();
      await controller.updateLeadStatus(
        { params: { id: ID }, body: { status: 'nuevo' } } as unknown as Request,
        res,
      );
      expect(status).toHaveBeenCalledWith(404);
    });
  });

  describe('listAudit', () => {
    it('devuelve la auditoría paginada', async () => {
      listAudit.execute.mockResolvedValue({ items: [], total: 0, page: 1, limit: 20 });
      const { res, json } = buildRes();
      await controller.listAudit({ query: {} } as unknown as Request, res);
      expect(listAudit.execute).toHaveBeenCalledWith(1, 20);
      expect(json).toHaveBeenCalledWith(expect.objectContaining({ success: true }));
    });
  });

  describe('rutas de auditoría', () => {
    it('solo expone GET /audit, sin edición ni borrado', () => {
      const layers = (adminRouter as Router).stack.filter((l) => l.route?.path?.startsWith('/audit'));
      const methods = layers.flatMap((l) => Object.keys((l.route as unknown as { methods: object }).methods));
      expect(methods).toEqual(['get']);
    });
  });
});
