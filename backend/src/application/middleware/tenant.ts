/**
 * Tenant Middleware - Extracción y Validación de Tenant
 * TEN-85: MT-BACK-003
 * 
 * Middleware para extraer tenantId de requests y validar acceso de usuarios a tenants
 */

import { Request, Response, NextFunction } from 'express';
import { Types } from 'mongoose';
import { TenantService } from '../services/TenantService';
import { buildTenantSuspendedResponse } from '../dtos/tenantSuspension';
import { Logger } from '../../infrastructure/services/Logger';
import { getCachedTenantStatus, setCachedTenantStatus } from './tenantStatusCache';

export { TENANT_STATUS_CACHE_TTL_MS, invalidateTenantStatusCache } from './tenantStatusCache';

const logger = new Logger({ module: 'TenantMiddleware' });

/**
 * Middleware para extraer tenantId del header X-Tenant-ID
 * Agrega req.tenantId si el header está presente y es válido
 * 
 * @param req - Express Request
 * @param res - Express Response
 * @param next - Express NextFunction
 */
export function extractTenantId(req: Request, res: Response, next: NextFunction): void {
  const tenantIdHeader = req.headers['x-tenant-id'] as string | undefined;

  // Verificar que el header existe (undefined o null)
  if (tenantIdHeader === undefined || tenantIdHeader === null) {
    // No es un error, algunos endpoints pueden no requerir tenant
    logger.debug('No X-Tenant-ID header found', { path: req.path });
    return next();
  }

  // Validar que es string y no está vacío
  if (typeof tenantIdHeader !== 'string' || tenantIdHeader.trim() === '') {
    logger.warn('Invalid tenantId format: not a string or empty', { tenantId: tenantIdHeader, path: req.path });
    res.status(400).json({
      error: 'Invalid tenant ID format',
      message: 'X-Tenant-ID must be a valid MongoDB ObjectId',
    });
    return;
  }

  // Validar formato ObjectId
  if (!Types.ObjectId.isValid(tenantIdHeader)) {
    logger.warn('Invalid tenantId format', { tenantId: tenantIdHeader, path: req.path });
    res.status(400).json({
      error: 'Invalid tenant ID format',
      message: 'X-Tenant-ID must be a valid MongoDB ObjectId',
    });
    return;
  }

  // Agregar tenantId a la request
  req.tenantId = tenantIdHeader;
  logger.debug('TenantId extracted', { tenantId: tenantIdHeader, path: req.path });
  next();
}

/**
 * Middleware para validar que el usuario tiene acceso al tenant solicitado
 * Requiere que req.user y req.tenantId estén presentes
 * 
 * @param tenantService - Instancia de TenantService
 * @returns Middleware function
 */
export interface RequireTenantAccessOptions {
  allowInactive?: boolean;
}

export function requireTenantAccess(tenantService: TenantService, options: RequireTenantAccessOptions = {}) {
  return async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    // Verificar que el usuario está autenticado
    if (!req.user) {
      logger.warn('Tenant access validation failed: user not authenticated', { path: req.path });
      res.status(401).json({
        error: 'Unauthorized',
        message: 'Authentication required',
      });
      return;
    }

    // Verificar que tenantId está presente
    if (!req.tenantId) {
      logger.warn('Tenant access validation failed: tenantId missing', {
        userId: req.user.id,
        path: req.path,
      });
      res.status(400).json({
        error: 'Tenant ID required',
        message: 'X-Tenant-ID header is required',
      });
      return;
    }

    try {
      // Validar acceso usando TenantService
      const accessResult = options.allowInactive
        ? await tenantService.validateTenantAccess(
            req.user.id,
            req.user.role,
            req.tenantId,
            { allowInactive: true },
          )
        : await tenantService.validateTenantAccess(
            req.user.id,
            req.user.role,
            req.tenantId,
          );

      if (!accessResult.hasAccess) {
        logger.warn('Tenant access denied', {
          userId: req.user.id,
          userRole: req.user.role,
          tenantId: req.tenantId,
          reason: accessResult.reason,
          path: req.path,
        });
        if (accessResult.tenantSuspended) {
          res.status(403).json(buildTenantSuspendedResponse());
          return;
        }
        res.status(403).json({
          success: false,
          error: 'Forbidden',
          message: accessResult.reason || 'Access denied to this tenant',
        });
        return;
      }

      // Acceso permitido
      logger.debug('Tenant access granted', {
        userId: req.user.id,
        userRole: req.user.role,
        tenantId: req.tenantId,
        path: req.path,
      });
      next();
    } catch (error) {
      const errorMessage = error instanceof Error ? error.message : 'Unknown error';
      logger.error('Error validating tenant access', {
        userId: req.user?.id,
        tenantId: req.tenantId,
        error: errorMessage,
        path: req.path,
      });
      res.status(500).json({
        error: 'Internal server error',
        message: 'Error validating tenant access',
      });
      return;
    }
  };
}

/**
 * Middleware que bloquea peticiones a clubes suspendidos (isActive=false)
 * con el error TENANT_SUSPENDED. Usa caché en memoria con TTL corto; la
 * reactivación se refleja al expirar el TTL o al invalidar la caché.
 */
export function requireActiveTenant(tenantService: TenantService) {
  return async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    const tenantId = req.tenantId;
    if (!tenantId) {
      logger.warn('Tenant status validation failed: tenantId missing', { path: req.path });
      res.status(400).json({
        error: 'Tenant ID required',
        message: 'X-Tenant-ID header is required',
      });
      return;
    }

    const cachedStatus = getCachedTenantStatus(tenantId);
    if (cachedStatus !== undefined) {
      if (!cachedStatus) {
        logger.warn('Tenant is suspended', { tenantId, path: req.path, cached: true });
        res.status(403).json(buildTenantSuspendedResponse());
        return;
      }
      return next();
    }

    try {
      const status = await tenantService.getTenantStatus(tenantId);
      if (!status) {
        logger.warn('Tenant status check failed: tenant not found', { tenantId, path: req.path });
        res.status(403).json({
          success: false,
          message: 'Tenant no encontrado',
        });
        return;
      }

      setCachedTenantStatus(tenantId, status.isActive);

      if (!status.isActive) {
        logger.warn('Tenant is suspended', { tenantId, path: req.path });
        res.status(403).json(buildTenantSuspendedResponse());
        return;
      }

      next();
    } catch (error) {
      const errorMessage = error instanceof Error ? error.message : 'Unknown error';
      logger.error('Error validating tenant status', {
        tenantId,
        error: errorMessage,
        path: req.path,
      });
      res.status(500).json({
        success: false,
        message: 'Error validating tenant status',
      });
    }
  };
}

/**
 * Middleware combinado: extrae tenantId y valida acceso
 * Útil para endpoints que siempre requieren tenant
 * 
 * @param tenantService - Instancia de TenantService
 * @returns Middleware function
 */
export function requireTenant(tenantService: TenantService) {
  return [
    extractTenantId,
    requireTenantAccess(tenantService),
  ];
}

/**
 * Igual que requireTenantAccess, pero deja pasar las peticiones sin club
 * (rutas de panel donde el header es opcional).
 */
export function requireTenantAccessIfPresent(
  tenantService: TenantService,
  options: RequireTenantAccessOptions = {},
) {
  const requireAccess = requireTenantAccess(tenantService, options);
  return (req: Request, res: Response, next: NextFunction): Promise<void> | void => {
    req.tenantId = req.params.tenantId ?? req.tenantId;
    if (!req.tenantId) return next();
    return requireAccess(req, res, next);
  };
}
