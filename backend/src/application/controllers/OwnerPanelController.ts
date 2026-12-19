import { Request, Response } from 'express';
import { z } from 'zod';
import { OwnerPanelUseCases } from '../../infrastructure/di/ownerPanelFactory';
import { LeadNotFoundError } from '../use-cases/OwnerPanelUseCases';
import { Logger } from '../../infrastructure/services/Logger';

const logger = new Logger({ module: 'OwnerPanelController' });

const PAGE_SIZE = 20;

export const LeadStatusSchema = z.enum(['nuevo', 'contactado', 'descartado']);

export const ListLeadsQuerySchema = z.object({
  status: LeadStatusSchema.optional(),
  page: z.coerce.number().int().min(1).default(1),
});

export const ListAuditQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
});

export const LeadIdParamsSchema = z.object({ id: z.string().regex(/^[a-f0-9]{24}$/i) });

export const UpdateLeadStatusBodySchema = z.object({ status: LeadStatusSchema });

export class OwnerPanelController {
  constructor(private readonly useCases: Pick<OwnerPanelUseCases, 'listLeads' | 'updateLeadStatus' | 'listAudit'>) {}

  listLeads = async (req: Request, res: Response): Promise<void> => {
    const query = ListLeadsQuerySchema.safeParse(req.query);
    if (!query.success) {
      res.status(400).json({ success: false, message: 'Parámetros inválidos', errors: query.error.issues });
      return;
    }
    try {
      const data = await this.useCases.listLeads.execute(query.data.status, query.data.page, PAGE_SIZE);
      res.json({ success: true, data });
    } catch (error) {
      logger.error('Error listando prospectos', { error: (error as Error).message });
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };

  updateLeadStatus = async (req: Request, res: Response): Promise<void> => {
    const params = LeadIdParamsSchema.safeParse(req.params);
    const body = UpdateLeadStatusBodySchema.safeParse(req.body);
    if (!params.success || !body.success) {
      const issues = [...(params.success ? [] : params.error.issues), ...(body.success ? [] : body.error.issues)];
      res.status(400).json({ success: false, message: 'Datos inválidos', errors: issues });
      return;
    }
    try {
      const data = await this.useCases.updateLeadStatus.execute(params.data.id, body.data.status);
      res.json({ success: true, data });
    } catch (error) {
      if (error instanceof LeadNotFoundError) {
        res.status(404).json({ success: false, message: error.message });
        return;
      }
      logger.error('Error actualizando prospecto', { error: (error as Error).message });
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };

  listAudit = async (req: Request, res: Response): Promise<void> => {
    const query = ListAuditQuerySchema.safeParse(req.query);
    if (!query.success) {
      res.status(400).json({ success: false, message: 'Parámetros inválidos', errors: query.error.issues });
      return;
    }
    try {
      const data = await this.useCases.listAudit.execute(query.data.page, PAGE_SIZE);
      res.json({ success: true, data });
    } catch (error) {
      logger.error('Error listando auditoría', { error: (error as Error).message });
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };
}
