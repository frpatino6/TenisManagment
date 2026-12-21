/**
 * SuperAdminController - Gestión de Tenants
 * TEN-87: MT-BACK-005
 *
 * Controlador para que Super Admin gestione tenants: crear, listar, actualizar, activar/desactivar.
 */

import { Request, Response } from 'express';
import { z } from 'zod';
import { TenantService, CreateTenantInput, UpdateTenantInput } from '../services/TenantService';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { TenantAdminModel } from '../../infrastructure/database/models/TenantAdminModel';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { MoneyReportService } from '../services/MoneyReportService';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { Logger } from '../../infrastructure/services/Logger';
import { RecordAuditUseCase } from '../use-cases/OwnerPanelUseCases';
import { AuditAction } from '../../domain/entities/AuditLog';
import {
  TenantAdminInviteService,
  TenantInviteNotFoundError,
  TenantInviteInactiveError,
  TenantInviteThrottledError,
} from '../services/TenantAdminInviteService';
import {
  PasswordSetupDisabledError,
  PasswordSetupRateLimitError,
  PasswordSetupSendError,
} from '../../domain/services/PasswordSetupMailer';
import { toSafeTenantConfig } from '../mappers/tenantResponse';
import {
  TenantPaymentsInputSchema,
  TenantPaymentSettingsInput,
  toPaymentSettingsInput,
} from '../dtos/paymentSettings';
import {
  PaymentSettingsValidationError,
  PaymentTenantNotFoundError,
  UpdateTenantPaymentSettings,
  assertCanActivateOnlinePayments,
} from '../use-cases/paymentSettings';

const logger = new Logger({ module: 'SuperAdminController' });

const CreateTenantSchema = z.object({
  name: z.string().trim().min(2),
  slug: z.string().trim().min(1).optional(),
  domain: z.string().trim().min(1).optional(),
  adminEmail: z.string().trim().toLowerCase().email(),
  adminName: z.string().trim().min(2),
  config: z.record(z.string(), z.unknown()).optional(),
});

const ListTenantsQuerySchema = z.object({ search: z.string().trim().max(100).optional() });

const escapeRegex = (value: string): string => value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

const TenantIdParamsSchema = z.object({ id: z.string().regex(/^[a-f0-9]{24}$/i) });

export class SuperAdminController {
  constructor(
    private readonly tenantService: TenantService,
    private readonly inviteService: TenantAdminInviteService = new TenantAdminInviteService(),
    private readonly recordAudit: RecordAuditUseCase,
    private readonly updatePaymentSettings: UpdateTenantPaymentSettings = new UpdateTenantPaymentSettings(),
  ) {}

  private extractPayments(
    config: unknown,
  ): {
    config: unknown;
    paymentsInput?: TenantPaymentSettingsInput;
    validationError?: string;
  } {
    if (!config || typeof config !== 'object') return { config };
    const record = config as Record<string, unknown>;
    if (record.payments === undefined) return { config };
    const rest = { ...record };
    delete rest.payments;
    if (record.payments === null) return { config: rest };
    const parsed = TenantPaymentsInputSchema.safeParse(record.payments);
    if (!parsed.success) {
      return {
        config,
        validationError: parsed.error.issues[0]?.message ?? 'La configuración de pagos no es válida',
      };
    }
    return { config: rest, paymentsInput: toPaymentSettingsInput(parsed.data) };
  }

  private recordAuditSafely = async (
    userId: string,
    action: AuditAction,
    tenantId: string,
    name: string,
  ): Promise<void> => {
    try {
      await this.recordAudit.execute(userId, action, tenantId, { name });
    } catch (error) {
      logger.error('Error registrando auditoría del tenant', {
        tenantId,
        action,
        error: (error as Error).message,
      });
    }
  };

  /**
   * POST /api/admin/tenants
   * Crear un nuevo tenant
   */
  createTenant = async (req: Request, res: Response): Promise<void> => {
    try {
      const userId = req.user?.id;
      if (!userId) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      const parsed = CreateTenantSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: 'Datos inválidos', errors: parsed.error.issues });
        return;
      }

      const { name, slug, domain, adminEmail, adminName } = parsed.data;
      const extracted = this.extractPayments(parsed.data.config);
      if (extracted.validationError) {
        res.status(400).json({ success: false, message: extracted.validationError });
        return;
      }

      if (extracted.paymentsInput) {
        assertCanActivateOnlinePayments(extracted.paymentsInput);
      }

      const input: CreateTenantInput = {
        name,
        slug,
        domain,
        adminEmail,
        adminName,
        config: extracted.config as CreateTenantInput['config'],
      };

      const tenant = await this.tenantService.createTenant(input, userId);
      if (extracted.paymentsInput) {
        try {
          await this.updatePaymentSettings.execute(
            tenant._id.toString(),
            userId,
            extracted.paymentsInput,
          );
        } catch (error) {
          try {
            await Promise.all([
              TenantAdminModel.deleteMany({ tenantId: tenant._id }),
              TenantModel.deleteOne({ _id: tenant._id }),
              AuthUserModel.deleteOne({ _id: tenant.adminUserId }),
            ]);
          } catch (cleanupError) {
            logger.error('Error revirtiendo tenant tras fallo en configuración de pagos', {
              tenantId: tenant._id.toString(),
              error: (cleanupError as Error).message,
            });
          }
          throw error;
        }
      }
      const welcomeEmail = await this.inviteService.sendWelcomeToNewAdmin(
        tenant.adminUserId.toString(),
        tenant._id.toString(),
      );

      res.status(201).json({
        id: tenant._id.toString(),
        name: tenant.name,
        slug: tenant.slug,
        domain: tenant.domain,
        isActive: tenant.isActive,
        createdAt: tenant.createdAt,
        welcomeEmail,
      });
    } catch (error) {
      logger.error('Error creando tenant', { error: (error as Error).message });
      if (error instanceof PaymentSettingsValidationError) {
        res.status(400).json({ success: false, message: error.message });
        return;
      }
      const message = (error as Error).message;
      if (message.includes('ya está') || message.includes('ya está en uso')) {
        res.status(409).json({ error: message });
      } else if (message.includes('Solo Super Admin')) {
        res.status(403).json({ error: message });
      } else {
        res.status(500).json({ error: 'Error interno del servidor' });
      }
    }
  };

  /**
   * POST /api/admin/tenants/:id/admin-invite
   * Reenviar correo de bienvenida al admin del club
   */
  resendAdminInvite = async (req: Request, res: Response): Promise<void> => {
    const params = TenantIdParamsSchema.safeParse(req.params);
    if (!params.success) {
      res.status(400).json({ error: 'Id de club inválido', errors: params.error.issues });
      return;
    }
    try {
      const { email } = await this.inviteService.resendWelcome(params.data.id);
      res.json({ message: 'Correo enviado', email });
    } catch (error) {
      logger.error('Error reenviando invitación al admin del club', {
        tenantId: params.data.id,
        error: (error as Error).message,
      });
      if (error instanceof TenantInviteNotFoundError) {
        res.status(404).json({ error: error.message });
      } else if (error instanceof TenantInviteInactiveError) {
        res.status(409).json({ error: error.message });
      } else if (error instanceof TenantInviteThrottledError || error instanceof PasswordSetupRateLimitError) {
        res.status(429).json({ error: (error as Error).message });
      } else if (error instanceof PasswordSetupDisabledError) {
        res.status(503).json({ error: error.message });
      } else if (error instanceof PasswordSetupSendError) {
        res.status(502).json({ error: error.message });
      } else {
        res.status(500).json({ error: 'Error interno del servidor' });
      }
    }
  };

  /**
   * GET /api/admin/tenants
   * Listar todos los tenants con métricas básicas
   */
  listTenants = async (req: Request, res: Response): Promise<void> => {
    try {
      const query = ListTenantsQuerySchema.safeParse(req.query ?? {});
      if (!query.success) {
        res.status(400).json({ error: 'Parámetros inválidos', errors: query.error.issues });
        return;
      }
      const filter = query.data.search
        ? { name: { $regex: escapeRegex(query.data.search), $options: 'i' } }
        : {};
      const tenants = await TenantModel.find(filter).sort({ createdAt: -1 }).lean();

      const tenantsWithMetrics = await Promise.all(
        tenants.map(async (tenant) => {
          const tenantId = tenant._id.toString();

          // Contar métricas
          const [bookingsCount, schedulesCount, paymentsCount, professorsCount, studentsCount] =
            await Promise.all([
              BookingModel.countDocuments({ tenantId: tenant._id }),
              ScheduleModel.countDocuments({ tenantId: tenant._id }),
              PaymentModel.countDocuments({ tenantId: tenant._id }),
              ProfessorTenantModel.countDocuments({ tenantId: tenant._id, isActive: true }),
              StudentTenantModel.countDocuments({ tenantId: tenant._id, isActive: true }),
            ]);

          return {
            id: tenantId,
            name: tenant.name,
            slug: tenant.slug,
            domain: tenant.domain,
            isActive: tenant.isActive,
            createdAt: tenant.createdAt,
            updatedAt: tenant.updatedAt,
            metrics: {
              bookings: bookingsCount,
              schedules: schedulesCount,
              payments: paymentsCount,
              professors: professorsCount,
              students: studentsCount,
            },
          };
        }),
      );

      res.json({ tenants: tenantsWithMetrics });
    } catch (error) {
      logger.error('Error listando tenants', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/admin/tenants/:id
   * Obtener tenant específico con métricas
   */
  getTenant = async (req: Request, res: Response): Promise<void> => {
    try {
      const { id } = req.params;

      const tenant = await this.tenantService.getTenantById(id);
      if (!tenant) {
        res.status(404).json({ error: 'Tenant no encontrado' });
        return;
      }

      // Obtener métricas
      const [bookingsCount, schedulesCount, paymentsCount, professorsCount, studentsCount] =
        await Promise.all([
          BookingModel.countDocuments({ tenantId: tenant._id }),
          ScheduleModel.countDocuments({ tenantId: tenant._id }),
          PaymentModel.countDocuments({ tenantId: tenant._id }),
          ProfessorTenantModel.countDocuments({ tenantId: tenant._id, isActive: true }),
          StudentTenantModel.countDocuments({ tenantId: tenant._id, isActive: true }),
        ]);

      res.json({
        id: tenant._id.toString(),
        name: tenant.name,
        slug: tenant.slug,
        domain: tenant.domain,
        config: toSafeTenantConfig(tenant.config),
        isActive: tenant.isActive,
        createdAt: tenant.createdAt,
        updatedAt: tenant.updatedAt,
        metrics: {
          bookings: bookingsCount,
          schedules: schedulesCount,
          payments: paymentsCount,
          professors: professorsCount,
          students: studentsCount,
        },
      });
    } catch (error) {
      logger.error('Error obteniendo tenant', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * PUT /api/admin/tenants/:id
   * Actualizar tenant
   */
  updateTenant = async (req: Request, res: Response): Promise<void> => {
    try {
      const userId = req.user?.id;
      if (!userId) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      const { id } = req.params;
      const { name, slug, domain, config, isActive } = req.body;
      const extracted = this.extractPayments(config);
      if (extracted.validationError) {
        res.status(400).json({ success: false, message: extracted.validationError });
        return;
      }

      if (extracted.paymentsInput) {
        await this.updatePaymentSettings.execute(id, userId, extracted.paymentsInput);
      }

      const cleanConfig = extracted.config;
      const hasTenantFields =
        name !== undefined ||
        slug !== undefined ||
        domain !== undefined ||
        isActive !== undefined ||
        (cleanConfig !== undefined &&
          typeof cleanConfig === 'object' &&
          Object.keys(cleanConfig as Record<string, unknown>).length > 0);

      const input: UpdateTenantInput = {
        name,
        slug,
        domain,
        config: cleanConfig as UpdateTenantInput['config'],
        isActive,
      };

      const tenant = hasTenantFields
        ? await this.tenantService.updateTenant(id, input, userId, 'super_admin')
        : await this.tenantService.getTenantById(id);

      if (!tenant) {
        res.status(404).json({ error: 'Tenant no encontrado' });
        return;
      }

      if (typeof isActive === 'boolean') {
        await this.recordAuditSafely(
          userId,
          isActive ? 'tenant.activated' : 'tenant.deactivated',
          tenant._id.toString(),
          tenant.name,
        );
      }

      res.json({
        id: tenant._id.toString(),
        name: tenant.name,
        slug: tenant.slug,
        domain: tenant.domain,
        config: toSafeTenantConfig(tenant.config),
        isActive: tenant.isActive,
        updatedAt: tenant.updatedAt,
      });
    } catch (error) {
      logger.error('Error actualizando tenant', { error: (error as Error).message });
      if (error instanceof PaymentSettingsValidationError) {
        res.status(400).json({ success: false, message: error.message });
        return;
      }
      if (error instanceof PaymentTenantNotFoundError) {
        res.status(404).json({ error: error.message });
        return;
      }
      const message = (error as Error).message;
      if (message.includes('no encontrado')) {
        res.status(404).json({ error: message });
      } else if (message.includes('ya está en uso')) {
        res.status(409).json({ error: message });
      } else if (message.includes('permisos')) {
        res.status(403).json({ error: message });
      } else {
        res.status(500).json({ error: 'Error interno del servidor' });
      }
    }
  };

  /**
   * PATCH /api/admin/tenants/:id/activate
   * Activar tenant
   */
  activateTenant = async (req: Request, res: Response): Promise<void> => {
    try {
      const userId = req.user?.id;
      if (!userId) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      const { id } = req.params;

      const tenant = await this.tenantService.updateTenant(
        id,
        { isActive: true },
        userId,
        'super_admin',
      );

      if (!tenant) {
        res.status(404).json({ error: 'Tenant no encontrado' });
        return;
      }

      await this.recordAuditSafely(userId, 'tenant.activated', tenant._id.toString(), tenant.name);

      res.json({
        id: tenant._id.toString(),
        name: tenant.name,
        isActive: tenant.isActive,
        message: 'Tenant activado exitosamente',
      });
    } catch (error) {
      logger.error('Error activando tenant', { error: (error as Error).message });
      const message = (error as Error).message;
      if (message.includes('no encontrado')) {
        res.status(404).json({ error: message });
      } else {
        res.status(500).json({ error: 'Error interno del servidor' });
      }
    }
  };

  /**
   * PATCH /api/admin/tenants/:id/deactivate
   * Desactivar tenant
   */
  deactivateTenant = async (req: Request, res: Response): Promise<void> => {
    try {
      const userId = req.user?.id;
      if (!userId) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      const { id } = req.params;

      const tenant = await this.tenantService.updateTenant(
        id,
        { isActive: false },
        userId,
        'super_admin',
      );

      if (!tenant) {
        res.status(404).json({ error: 'Tenant no encontrado' });
        return;
      }

      await this.recordAuditSafely(userId, 'tenant.deactivated', tenant._id.toString(), tenant.name);

      res.json({
        id: tenant._id.toString(),
        name: tenant.name,
        isActive: tenant.isActive,
        message: 'Tenant desactivado exitosamente',
      });
    } catch (error) {
      logger.error('Error desactivando tenant', { error: (error as Error).message });
      const message = (error as Error).message;
      if (message.includes('no encontrado')) {
        res.status(404).json({ error: message });
      } else {
        res.status(500).json({ error: 'Error interno del servidor' });
      }
    }
  };

  /**
   * GET /api/admin/metrics
   * Obtener métricas globales del sistema
   */
  getGlobalMetrics = async (req: Request, res: Response): Promise<void> => {
    try {
      const [
        totalTenants,
        activeTenants,
        totalBookings,
        totalSchedules,
        totalPayments,
        totalProfessors,
        totalStudents,
      ] = await Promise.all([
        TenantModel.countDocuments({}),
        TenantModel.countDocuments({ isActive: true }),
        BookingModel.countDocuments({}),
        ScheduleModel.countDocuments({}),
        PaymentModel.countDocuments({}),
        ProfessorTenantModel.countDocuments({ isActive: true }),
        StudentTenantModel.countDocuments({ isActive: true }),
      ]);

      // Calcular ingresos totales
      const moneyReport = new MoneyReportService();
      const [{ total: totalRevenue }, receivable] = await Promise.all([
        moneyReport.getCollected({}),
        moneyReport.getReceivable({}),
      ]);

      res.json({
        collected: totalRevenue,
        pending: receivable.total,
        pendingPayments: receivable.pending,
        accrued: receivable.accrued,
        tenants: {
          total: totalTenants,
          active: activeTenants,
          inactive: totalTenants - activeTenants,
        },
        bookings: {
          total: totalBookings,
        },
        schedules: {
          total: totalSchedules,
        },
        payments: {
          total: totalPayments,
          revenue: totalRevenue,
        },
        users: {
          professors: totalProfessors,
          students: totalStudents,
        },
      });
    } catch (error) {
      logger.error('Error obteniendo métricas globales', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };
}
