import { Request, Response } from 'express';
import { ZodError } from 'zod';
import { CourtAdminUseCases, createCourtAdminUseCases } from '../../infrastructure/di/courtAdminFactory';
import { BookingConflictError } from '../../domain/errors/BookingErrors';
import {
  CourtBlockConflictError,
  CourtBlockNotFoundError,
  CourtHasFutureBookingsError,
  CourtNotFoundError,
} from '../../domain/errors/CourtErrors';
import {
  CourtBlockParamsSchema,
  CourtCalendarQuerySchema,
  CourtIdParamsSchema,
  CreateCourtBlockBodySchema,
  ListCourtBlocksQuerySchema,
} from '../dtos/courtBlock';
import { sendValidationError } from './cancellationHttp';
import { Logger } from '../../infrastructure/services/Logger';

const logger = new Logger({ module: 'CourtAdminController' });

export function sendCourtAdminError(res: Response, error: unknown): Response {
  if (error instanceof ZodError) {
    return sendValidationError(res, error);
  }
  if (error instanceof CourtBlockConflictError) {
    return res.status(error.httpStatus).json({
      success: false,
      message: error.message,
      data: { conflicts: error.conflicts },
    });
  }
  if (
    error instanceof CourtNotFoundError ||
    error instanceof CourtBlockNotFoundError ||
    error instanceof CourtHasFutureBookingsError ||
    error instanceof BookingConflictError
  ) {
    return res.status(error.httpStatus).json({ success: false, message: error.message });
  }
  logger.error('Error en gestión de canchas', { error: error instanceof Error ? error.message : String(error) });
  return res.status(500).json({ success: false, message: 'Error interno del servidor' });
}

export class CourtAdminController {
  constructor(private readonly useCases: CourtAdminUseCases = createCourtAdminUseCases()) {}

  private requireTenant(req: Request, res: Response): string | null {
    if (!req.tenantId) {
      res.status(400).json({ success: false, message: 'Tenant ID requerido' });
      return null;
    }
    return req.tenantId;
  }

  getCalendar = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = this.requireTenant(req, res);
      if (!tenantId) return;
      const { date } = CourtCalendarQuerySchema.parse(req.query);
      const data = await this.useCases.getCalendar.execute({ tenantId, date });
      res.json({ success: true, data });
    } catch (error) {
      sendCourtAdminError(res, error);
    }
  };

  deleteCourt = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = this.requireTenant(req, res);
      if (!tenantId) return;
      const { id } = CourtIdParamsSchema.parse(req.params);
      await this.useCases.deleteCourt.execute({ tenantId, courtId: id });
      res.json({ success: true, data: { id }, message: 'Cancha eliminada exitosamente', id });
    } catch (error) {
      sendCourtAdminError(res, error);
    }
  };

  createBlock = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = this.requireTenant(req, res);
      if (!tenantId) return;
      const createdBy = req.user?.id;
      if (!createdBy) {
        res.status(401).json({ success: false, message: 'Usuario no autenticado' });
        return;
      }
      const { id } = CourtIdParamsSchema.parse(req.params);
      const body = CreateCourtBlockBodySchema.parse(req.body);
      const block = await this.useCases.createBlock.execute({
        tenantId,
        courtId: id,
        createdBy,
        startTime: body.startTime,
        endTime: body.endTime,
        reason: body.reason,
      });
      res.status(201).json({ success: true, data: block, message: 'Bloqueo creado exitosamente' });
    } catch (error) {
      sendCourtAdminError(res, error);
    }
  };

  listBlocks = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = this.requireTenant(req, res);
      if (!tenantId) return;
      const { id } = CourtIdParamsSchema.parse(req.params);
      const { from, to } = ListCourtBlocksQuerySchema.parse(req.query);
      const blocks = await this.useCases.listBlocks.execute({ tenantId, courtId: id, from, to });
      res.json({ success: true, data: blocks });
    } catch (error) {
      sendCourtAdminError(res, error);
    }
  };

  deleteBlock = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = this.requireTenant(req, res);
      if (!tenantId) return;
      const { id, blockId } = CourtBlockParamsSchema.parse(req.params);
      await this.useCases.deleteBlock.execute({ tenantId, courtId: id, blockId });
      res.json({ success: true, data: { id: blockId }, message: 'Bloqueo eliminado exitosamente' });
    } catch (error) {
      sendCourtAdminError(res, error);
    }
  };
}
