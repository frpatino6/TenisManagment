import { Request, Response, NextFunction } from 'express';

/**
 * Exige que la petición traiga un club activo (X-Tenant-ID), para rutas que
 * no pueden operar sin él aunque el panel lo trate como opcional.
 */
export function requireActiveClub(req: Request, res: Response, next: NextFunction): void {
  if (!req.tenantId) {
    res.status(400).json({ success: false, message: 'X-Tenant-ID es requerido' });
    return;
  }
  next();
}
