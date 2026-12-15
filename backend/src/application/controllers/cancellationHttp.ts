import { Response } from 'express';
import { ZodError } from 'zod';
import {
  BookingForbiddenError,
  BookingNotCancellableError,
  BookingNotFoundError,
} from '../../domain/errors/CancellationErrors';
import { Logger } from '../../infrastructure/services/Logger';

export function sendValidationError(res: Response, error: ZodError): Response {
  return res.status(400).json({
    success: false,
    message: error.issues[0]?.message ?? 'Datos inválidos',
    errors: error.issues.map((issue) => ({ path: issue.path.join('.'), message: issue.message })),
  });
}

export function sendCancellationError(res: Response, error: unknown, logger: Logger): Response {
  if (error instanceof ZodError) {
    return sendValidationError(res, error);
  }
  if (
    error instanceof BookingNotFoundError ||
    error instanceof BookingForbiddenError ||
    error instanceof BookingNotCancellableError
  ) {
    return res.status(error.httpStatus).json({ success: false, message: error.message });
  }
  logger.error('Error cancelando reserva', { error: error instanceof Error ? error.message : String(error) });
  return res.status(500).json({ success: false, message: 'Error interno del servidor' });
}
