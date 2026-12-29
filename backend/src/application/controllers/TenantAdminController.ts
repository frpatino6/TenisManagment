/**
 * TenantAdminController - Gestión del Centro
 * TEN-88: MT-BACK-006
 *
 * Controlador para que Tenant Admin gestione su centro: configuración, profesores, canchas, reportes.
 */

import { Request, Response } from 'express';
import { z } from 'zod';
import { TenantService, UpdateTenantInput } from '../services/TenantService';
import { DirectoryListingBodySchema } from '../dtos/joinRequest';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { TenantAdminModel } from '../../infrastructure/database/models/TenantAdminModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { CourtModel, CourtDocument } from '../../infrastructure/database/models/CourtModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { TransactionModel } from '../../infrastructure/database/models/TransactionModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { Logger } from '../../infrastructure/services/Logger';
import { Types } from 'mongoose';
import { EmailService } from '../../infrastructure/services/EmailService';
import { BalanceService } from '../services/BalanceService';
import { MoneyReportService } from '../services/MoneyReportService';
import { BookingService } from '../services/BookingService';
import { CancelBookingUseCase } from '../use-cases/CancelBookingUseCase';
import { GetDaySummaryUseCase } from '../use-cases/GetDaySummaryUseCase';
import { GetOnboardingStatusUseCase } from '../use-cases/GetOnboardingStatusUseCase';
import { createCancelBookingUseCase } from '../../infrastructure/di/cancelBookingFactory';
import { BookingIdParamsSchema, CancelBookingBodySchema, CancellationPolicySchema } from '../dtos/cancellation';
import { sendCancellationError, sendValidationError } from './cancellationHttp';
import {
  ConfirmBookingBodySchema,
  ConfirmPaymentBodySchema,
  BalanceMovementsQuerySchema, ResourceIdParamsSchema,
  UpdateStudentBalanceBodySchema,
} from '../dtos/balance';
import { BookingConflictError } from '../../domain/errors/BookingErrors';
import { clubNow } from '../../domain/services/ClubTime';
import { toSafeTenantConfig } from '../mappers/tenantResponse';
import {
  PaymentSettingsPutSchema,
  TenantPaymentsInputSchema,
  TenantPaymentSettingsInput,
  toPaymentSettingsInput,
  toPaymentSettingsInputFromPut,
} from '../dtos/paymentSettings';
import {
  GetTenantPaymentStatus,
  PaymentSettingsValidationError,
  PaymentTenantNotFoundError,
  UpdateTenantPaymentSettings,
} from '../use-cases/paymentSettings';

const logger = new Logger({ module: 'TenantAdminController' });

export class TenantAdminController {
  private emailService = new EmailService();
  private balanceService = new BalanceService();
  private moneyReportService = new MoneyReportService(this.balanceService);
  private bookingService = new BookingService();
  private readonly getPaymentStatusUseCase: GetTenantPaymentStatus;
  private readonly updatePaymentSettingsUseCase: UpdateTenantPaymentSettings;
  private readonly getDaySummaryUseCase: GetDaySummaryUseCase;
  private readonly getOnboardingStatusUseCase: GetOnboardingStatusUseCase;

  constructor(
    private readonly tenantService: TenantService,
    private readonly cancelBookingUseCase: CancelBookingUseCase = createCancelBookingUseCase(),
    paymentSettings?: {
      getStatus: GetTenantPaymentStatus;
      update: UpdateTenantPaymentSettings;
    },
    getDaySummaryUseCase?: GetDaySummaryUseCase,
    getOnboardingStatusUseCase?: GetOnboardingStatusUseCase,
  ) {
    this.getPaymentStatusUseCase = paymentSettings?.getStatus ?? new GetTenantPaymentStatus();
    this.updatePaymentSettingsUseCase =
      paymentSettings?.update ?? new UpdateTenantPaymentSettings();
    this.getDaySummaryUseCase =
      getDaySummaryUseCase ?? new GetDaySummaryUseCase(this.moneyReportService);
    this.getOnboardingStatusUseCase =
      getOnboardingStatusUseCase ?? new GetOnboardingStatusUseCase();
  }

  /**
   * GET /api/tenant/me
   * Obtener información del tenant del admin autenticado
   */
  getTenantInfo = async (req: Request, res: Response): Promise<void> => {
    try {
      const userId = req.user?.id;
      if (!userId) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      // Obtener el tenant del admin
      const tenantAdmin = await TenantAdminModel.findOne({
        adminUserId: userId,
        isActive: true,
      }).populate('tenantId');

      if (!tenantAdmin) {
        res.status(404).json({ error: 'No eres admin de ningún tenant' });
        return;
      }

      const tenant = tenantAdmin.tenantId as any;

      res.json({
        id: tenant._id.toString(),
        name: tenant.name,
        slug: tenant.slug,
        domain: tenant.domain,
        config: toSafeTenantConfig(tenant.config),
        isActive: tenant.isActive,
        listedInDirectory: tenant.listedInDirectory ?? true,
        createdAt: tenant.createdAt,
        updatedAt: tenant.updatedAt,
      });
    } catch (error) {
      logger.error('Error obteniendo información del tenant', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/onboarding
   * Obtener estado del onboarding del tenant
   */
  getOnboardingStatus = async (req: Request, res: Response): Promise<void> => {
    try {
      const userId = req.user?.id;
      if (!userId) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      const tenantAdmin = await TenantAdminModel.findOne({
        adminUserId: userId,
        isActive: true,
      });

      if (!tenantAdmin) {
        res.status(404).json({ error: 'No eres admin de ningún tenant' });
        return;
      }

      const tenantId = tenantAdmin.tenantId.toString();
      const status = await this.getOnboardingStatusUseCase.execute(tenantId);

      res.json(status);
    } catch (error) {
      logger.error('Error obteniendo estado del onboarding', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * PUT /api/tenant/me
   * Actualizar configuración del tenant
   */
  updateTenantConfig = async (req: Request, res: Response): Promise<void> => {
    try {
      const userId = req.user?.id;
      if (!userId) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      // Obtener el tenant del admin
      const tenantAdmin = await TenantAdminModel.findOne({
        adminUserId: userId,
        isActive: true,
      });

      if (!tenantAdmin) {
        res.status(404).json({ error: 'No eres admin de ningún tenant' });
        return;
      }

      const { name, slug, domain } = req.body;
      let config = req.body.config;
      let paymentsInput: TenantPaymentSettingsInput | undefined;

      if (config && typeof config === 'object' && config.payments !== undefined) {
        if (config.payments !== null) {
          const parsedPayments = TenantPaymentsInputSchema.safeParse(config.payments);
          if (!parsedPayments.success) {
            sendValidationError(res, parsedPayments.error);
            return;
          }
          paymentsInput = toPaymentSettingsInput(parsedPayments.data);
        }
        const restConfig = { ...config };
        delete restConfig.payments;
        config = restConfig;
      }

      if (config?.cancellationPolicy !== undefined) {
        const policy = CancellationPolicySchema.safeParse(config.cancellationPolicy);
        if (!policy.success) {
          sendValidationError(res, policy.error);
          return;
        }
        config = { ...config, cancellationPolicy: policy.data };
      }

      const tenantId = tenantAdmin.tenantId.toString();
      if (paymentsInput) {
        await this.updatePaymentSettingsUseCase.execute(tenantId, userId, paymentsInput);
      }

      const hasTenantFields =
        name !== undefined ||
        slug !== undefined ||
        domain !== undefined ||
        (config !== undefined && Object.keys(config).length > 0);

      const input: UpdateTenantInput = {
        name,
        slug,
        domain,
        config,
      };

      const tenant = hasTenantFields
        ? await this.tenantService.updateTenant(tenantId, input, userId, 'tenant_admin')
        : await this.tenantService.getTenantById(tenantId);

      if (!tenant) {
        res.status(404).json({ error: 'Tenant no encontrado' });
        return;
      }

      res.json({
        id: tenant._id.toString(),
        name: tenant.name,
        slug: tenant.slug,
        domain: tenant.domain,
        config: toSafeTenantConfig(tenant.config),
        updatedAt: tenant.updatedAt,
      });
    } catch (error) {
      logger.error('Error actualizando configuración del tenant', { error: (error as Error).message });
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
   * GET /api/tenant/payment-settings
   */
  getPaymentSettings = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }
      const status = await this.getPaymentStatusUseCase.execute(tenantId);
      res.json(status);
    } catch (error) {
      if (error instanceof PaymentTenantNotFoundError) {
        res.status(404).json({ error: error.message });
        return;
      }
      logger.error('Error obteniendo configuración de pagos', {
        tenantId: req.tenantId,
        error: (error as Error).message,
      });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * PUT /api/tenant/payment-settings
   */
  updatePaymentSettings = async (req: Request, res: Response): Promise<void> => {
    try {
      const userId = req.user?.id;
      const tenantId = req.tenantId;
      if (!userId) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const parsed = PaymentSettingsPutSchema.safeParse(req.body ?? {});
      if (!parsed.success) {
        sendValidationError(res, parsed.error);
        return;
      }

      const status = await this.updatePaymentSettingsUseCase.execute(
        tenantId,
        userId,
        toPaymentSettingsInputFromPut(parsed.data),
      );
      res.json(status);
    } catch (error) {
      if (error instanceof PaymentTenantNotFoundError) {
        res.status(404).json({ error: error.message });
        return;
      }
      if (error instanceof PaymentSettingsValidationError) {
        res.status(400).json({ success: false, message: error.message });
        return;
      }
      logger.error('Error actualizando configuración de pagos', {
        tenantId: req.tenantId,
        error: (error as Error).message,
      });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/payments
   * Listar transacciones de pago del tenant (Wompi/Stripe)
   */
  listPayments = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const schema = z.object({
        page: z.coerce.number().int().min(1).default(1),
        limit: z.coerce.number().int().min(1).max(100).default(20),
        from: z.string().optional(),
        to: z.string().optional(),
        status: z
          .enum(['PENDING', 'APPROVED', 'DECLINED', 'VOIDED', 'ERROR', 'pending', 'paid'])
          .optional(),
        gateway: z.enum(['WOMPI', 'STRIPE']).optional(),
        paymentMethodType: z.string().optional(),
        channel: z.enum(['wallet', 'direct']).optional(),
        search: z.string().optional(),
      });

      const {
        page,
        limit,
        from,
        to,
        status,
        gateway,
        paymentMethodType,
        channel,
        search,
      } = schema.parse(
        req.query,
      );

      const filter: Record<string, unknown> = {
        tenantId: new Types.ObjectId(tenantId),
      };
      const andClauses: Record<string, unknown>[] = [];
      if (status) {
        filter.status = status;
      }
      if (gateway) {
        filter.gateway = gateway;
      }
      if (paymentMethodType) {
        const normalizedMethod = paymentMethodType.toUpperCase();
        andClauses.push({
          $or: [
            { paymentMethodType: paymentMethodType },
            { paymentMethodType: normalizedMethod },
            {
              'metadata.webhookEvent.data.transaction.payment_method_type':
                paymentMethodType,
            },
            {
              'metadata.webhookEvent.data.transaction.payment_method_type':
                normalizedMethod,
            },
            {
              'metadata.webhookEvent.data.transaction.payment_method.type':
                paymentMethodType,
            },
            {
              'metadata.webhookEvent.data.transaction.payment_method.type':
                normalizedMethod,
            },
          ],
        });
      }
      if (channel === 'direct') {
        andClauses.push({ 'metadata.bookingInfo': { $exists: true } });
      }
      if (channel === 'wallet') {
        andClauses.push({
          $or: [
            { 'metadata.bookingInfo': { $exists: false } },
            { 'metadata.bookingInfo': null },
          ],
        });
      }

      if (from || to) {
        const createdAtFilter: { $gte?: Date; $lte?: Date } = {};
        if (from) {
          const startDate = new Date(from);
          if (Number.isNaN(startDate.getTime())) {
            res.status(400).json({ error: 'Fecha inválida (from)' });
            return;
          }
          createdAtFilter.$gte = startDate;
        }
        if (to) {
          const endDate = new Date(to);
          if (Number.isNaN(endDate.getTime())) {
            res.status(400).json({ error: 'Fecha inválida (to)' });
            return;
          }
          endDate.setHours(23, 59, 59, 999);
          createdAtFilter.$lte = endDate;
        }
        filter.createdAt = createdAtFilter;
      }
      if (andClauses.length > 0) {
        filter.$and = andClauses;
      }

      const skip = (page - 1) * limit;

      // Filter for manual payments (from PaymentModel)
      // EXCLUSIÓN CRÍTICA: No mostrar pagos que son 'online' para evitar duplicidad con TransactionModel
      const manualFilter: any = {
        tenantId: new Types.ObjectId(tenantId),
        isOnline: { $ne: true },
        method: { $ne: 'wallet' }
      };

      if (from || to) {
        const dateFilter: any = {};
        if (from) dateFilter.$gte = new Date(from);
        if (to) {
          const endDate = new Date(to);
          endDate.setHours(23, 59, 59, 999);
          dateFilter.$lte = endDate;
        }
        manualFilter.date = dateFilter;
      }

      if (status) {
        // Map transaction status to payment status if needed
        if (status === 'APPROVED') manualFilter.status = 'paid';
        else if (status === 'PENDING') manualFilter.status = 'pending';
        else if (status === 'VOIDED') manualFilter.status = 'cancelled';
        else if (status === 'pending') manualFilter.status = 'pending';
        else if (status === 'paid') manualFilter.status = 'paid';
      }

      // Search by student name
      if (search && search.trim()) {
        const students = await StudentModel.find({
          name: { $regex: search.trim(), $options: 'i' }
        }).select('_id').lean();

        const studentIds = students.map(s => s._id);

        if (studentIds.length > 0) {
          filter.studentId = { $in: studentIds };
          manualFilter.studentId = { $in: studentIds };
        } else {
          // No students found, return empty results
          res.status(200).json({
            payments: [],
            pagination: {
              page,
              limit,
              total: 0,
              totalPages: 0,
            },
          });
          return;
        }
      }

      const [
        transactions,
        manualPayments,
        totalTransactions,
        totalManual,
        onlineSumResult,
        manualSumResult
      ] = await Promise.all([
        TransactionModel.find(filter)
          .sort({ createdAt: -1 })
          .skip(skip)
          .limit(limit)
          .populate('studentId', 'name')
          .lean(),
        PaymentModel.find(manualFilter)
          .sort({ date: -1 })
          .skip(skip)
          .limit(limit)
          .populate('studentId', 'name')
          .lean(),
        TransactionModel.countDocuments(filter),
        PaymentModel.countDocuments(manualFilter),
        TransactionModel.aggregate([
          { $match: filter },
          { $group: { _id: null, total: { $sum: '$amount' } } }
        ]),
        PaymentModel.aggregate([
          { $match: manualFilter },
          { $group: { _id: null, total: { $sum: '$amount' } } }
        ])
      ]);

      const totalAmount = (onlineSumResult[0]?.total || 0) + (manualSumResult[0]?.total || 0);

      const onlinePayments = transactions.map((transaction) => ({
        id: transaction._id.toString(),
        reference: transaction.reference,
        amount: transaction.amount,
        currency: transaction.currency,
        status: transaction.status,
        gateway: transaction.gateway,
        date: transaction.createdAt,
        studentName: (transaction.studentId as any)?.name ?? 'Estudiante',
        paymentMethodType: transaction.paymentMethodType ?? null,
        customerEmail: transaction.customerEmail ?? null,
        channel: transaction.metadata?.bookingInfo ? 'direct' : 'wallet',
        type: 'online',
      }));

      const offlinePayments = manualPayments.map((payment: any) => ({
        id: payment._id.toString(),
        reference: `MAN-${payment._id.toString().substring(0, 8).toUpperCase()}`,
        amount: payment.amount,
        currency: 'COP',
        status: payment.status === 'paid' ? 'APPROVED' :
          payment.status === 'pending' ? 'PENDING' :
            payment.status === 'cancelled' ? 'VOIDED' : payment.status.toUpperCase(),
        gateway: 'MANUAL',
        date: payment.date,
        studentName: (payment.studentId as any)?.name ?? 'Estudiante',
        paymentMethodType: payment.method === 'cash' ? 'EFECTIVO' : payment.method.toUpperCase(),
        customerEmail: null,
        channel: 'direct',
        type: 'manual',
        description: payment.description,
      }));

      // Combine and sort by date descending
      const allPayments = [...onlinePayments, ...offlinePayments]
        .sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime())
        .slice(0, limit);

      res.json({
        payments: allPayments,
        totalAmount,
        pagination: {
          total: totalTransactions + totalManual,
          page,
          limit,
          totalPages: Math.ceil((totalTransactions + totalManual) / limit),
        },
      });
    } catch (error) {
      logger.error('Error al listar pagos', {
        error: (error as Error).message,
        tenantId: req.tenantId,
      });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Confirm a manual payment
   * PATCH /api/tenant/payments/:id/confirm
   */
  confirmManualPayment = async (req: Request, res: Response): Promise<void> => {
    try {
      const { id } = req.params;
      const tenantId = req.tenantId;

      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const params = ResourceIdParamsSchema.safeParse(req.params);
      if (!params.success) {
        sendValidationError(res, params.error);
        return;
      }
      const body = ConfirmPaymentBodySchema.safeParse(req.body ?? {});
      if (!body.success) {
        sendValidationError(res, body.error);
        return;
      }
      const { method, note } = body.data;
      const collectedBy = req.user?.id;

      const payment = await PaymentModel.findOne({
        _id: new Types.ObjectId(id),
        tenantId: new Types.ObjectId(tenantId),
      });

      if (!payment) {
        res.status(404).json({ error: 'Pago no encontrado' });
        return;
      }

      if (payment.status === 'paid') {
        res.status(400).json({ error: 'El pago ya ha sido confirmado' });
        return;
      }

      const balanceBefore = await this.balanceService.calculateBalance(payment.studentId, payment.tenantId);

      payment.status = 'paid';
      payment.method = method;
      payment.note = note;
      payment.collectedBy = collectedBy;
      payment.date = new Date();
      await payment.save();

      await this.balanceService.recordManualCollection(payment, balanceBefore, collectedBy);

      logger.info('Pago manual confirmado por admin', {
        paymentId: id,
        tenantId,
      });

      res.json({
        success: true,
        data: {
          id: payment._id.toString(),
          status: payment.status,
          method: payment.method,
          note: payment.note ?? null,
          paidAt: payment.date.toISOString(),
        },
        message: 'Pago confirmado',
      });
    } catch (error) {
      logger.error('Error al confirmar pago manual', {
        error: (error as Error).message,
        paymentId: req.params.id,
      });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * PUT /api/tenant/operating-hours
   * Configurar horarios de operación del centro
   */
  updateOperatingHours = async (req: Request, res: Response): Promise<void> => {
    try {
      const userId = req.user?.id;
      if (!userId) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      // Obtener el tenant del admin
      const tenantAdmin = await TenantAdminModel.findOne({
        adminUserId: userId,
        isActive: true,
      });

      if (!tenantAdmin) {
        res.status(404).json({ error: 'No eres admin de ningún tenant' });
        return;
      }

      const { schedule } = req.body;

      logger.info('Actualizando horarios de operación', {
        schedule,
        tenantId: tenantAdmin.tenantId.toString()
      });

      // Validaciones
      if (!schedule || !Array.isArray(schedule)) {
        res.status(400).json({ error: 'schedule es requerido y debe ser un array' });
        return;
      }

      if (schedule.length === 0) {
        res.status(400).json({ error: 'schedule debe contener al menos un día' });
        return;
      }

      // Validar formato de hora (HH:mm)
      const timeRegex = /^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$/;

      // Validar cada día en el schedule
      const seenDays = new Set<number>();
      for (const daySchedule of schedule) {
        // Validar estructura
        if (typeof daySchedule.dayOfWeek !== 'number' ||
          typeof daySchedule.open !== 'string' ||
          typeof daySchedule.close !== 'string') {
          res.status(400).json({
            error: 'Cada día debe tener dayOfWeek (number), open (string) y close (string)'
          });
          return;
        }

        // Validar dayOfWeek (0-6)
        if (daySchedule.dayOfWeek < 0 || daySchedule.dayOfWeek > 6) {
          res.status(400).json({
            error: `dayOfWeek debe estar entre 0 y 6 (0=Domingo, 6=Sábado). Día inválido: ${daySchedule.dayOfWeek}`
          });
          return;
        }

        // Validar que no haya días duplicados
        if (seenDays.has(daySchedule.dayOfWeek)) {
          res.status(400).json({
            error: `El día ${daySchedule.dayOfWeek} está duplicado en el schedule`
          });
          return;
        }
        seenDays.add(daySchedule.dayOfWeek);

        // Validar formato de hora
        if (!timeRegex.test(daySchedule.open) || !timeRegex.test(daySchedule.close)) {
          res.status(400).json({
            error: `El formato de hora debe ser HH:mm (ej: 08:00, 20:00). Día: ${daySchedule.dayOfWeek}`
          });
          return;
        }

        const [openHour, openMinute] = daySchedule.open.split(':').map(Number);
        const [closeHour, closeMinute] = daySchedule.close.split(':').map(Number);

        // Validar rangos
        if (openHour < 0 || openHour >= 24 || openMinute < 0 || openMinute >= 60) {
          res.status(400).json({ error: `Hora de apertura inválida para el día ${daySchedule.dayOfWeek}` });
          return;
        }

        if (closeHour < 0 || closeHour > 24 || closeMinute < 0 || closeMinute >= 60) {
          res.status(400).json({ error: `Hora de cierre inválida para el día ${daySchedule.dayOfWeek}` });
          return;
        }

        // Convertir a minutos para comparar
        const openMinutes = openHour * 60 + openMinute;
        const closeMinutes = closeHour * 60 + closeMinute;

        if (openMinutes >= closeMinutes) {
          res.status(400).json({
            error: `La hora de apertura debe ser anterior a la hora de cierre para el día ${daySchedule.dayOfWeek}`
          });
          return;
        }
      }

      // Obtener tenant actual
      const tenant = await TenantModel.findById(tenantAdmin.tenantId);
      if (!tenant) {
        res.status(404).json({ error: 'Tenant no encontrado' });
        return;
      }

      // Actualizar operatingHours en la configuración
      // Convertir tenant.config a objeto plano para evitar problemas con objetos Mongoose
      const currentConfig = tenant.config ? JSON.parse(JSON.stringify(tenant.config)) : {};

      // Ordenar schedule por dayOfWeek para consistencia
      const sortedSchedule = [...schedule].sort((a, b) => a.dayOfWeek - b.dayOfWeek);

      const operatingHours = {
        schedule: sortedSchedule,
      };

      const updatedConfig = {
        ...currentConfig,
        operatingHours,
      };

      logger.info('Configuración a guardar', {
        tenantId: tenantAdmin.tenantId.toString(),
        configKeys: Object.keys(updatedConfig),
        operatingHours: JSON.stringify(operatingHours)
      });

      const input: UpdateTenantInput = {
        config: updatedConfig,
      };

      const updatedTenant = await this.tenantService.updateTenant(
        tenantAdmin.tenantId.toString(),
        input,
        userId,
        'tenant_admin',
      );

      logger.info('Tenant actualizado', {
        tenantId: tenantAdmin.tenantId.toString(),
        operatingHours: updatedTenant?.config?.operatingHours
      });

      if (!updatedTenant) {
        res.status(404).json({ error: 'Tenant no encontrado' });
        return;
      }

      logger.info('Horarios de operación actualizados', {
        tenantId: tenantAdmin.tenantId.toString(),
        schedule: sortedSchedule,
        updatedBy: userId
      });

      res.json({
        id: updatedTenant._id.toString(),
        name: updatedTenant.name,
        slug: updatedTenant.slug,
        domain: updatedTenant.domain,
        config: toSafeTenantConfig(updatedTenant.config),
        isActive: updatedTenant.isActive,
        createdAt: updatedTenant.createdAt,
        updatedAt: updatedTenant.updatedAt,
      });
    } catch (error) {
      logger.error('Error actualizando horarios de operación', { error: (error as Error).message });
      const message = (error as Error).message;
      if (message.includes('no encontrado')) {
        res.status(404).json({ error: message });
      } else if (message.includes('permisos')) {
        res.status(403).json({ error: message });
      } else {
        res.status(500).json({ error: 'Error interno del servidor' });
      }
    }
  };

  /**
   * GET /api/tenant/professors
   * Listar profesores del tenant
   */
  listProfessors = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const professorTenants = await ProfessorTenantModel.find({
        tenantId: new Types.ObjectId(tenantId),
      })
        .populate('professorId')
        .lean();

      const professorsData = await Promise.all(
        professorTenants.map(async (pt) => {
          const professor = pt.professorId as any;

          if (!professor) {
            return null;
          }

          const professorAuth = await AuthUserModel.findById(professor.authUserId).lean();

          // Contar bookings del profesor en este tenant
          const bookingsCount = await BookingModel.countDocuments({
            professorId: professor._id,
            tenantId: new Types.ObjectId(tenantId),
          });

          return {
            id: professor._id.toString(),
            name: professor.name,
            email: professor.email,
            phone: professor.phone,
            specialties: professor.specialties,
            hourlyRate: professor.hourlyRate,
            experienceYears: professor.experienceYears,
            pricing: pt.pricing,
            isActive: pt.isActive,
            joinedAt: pt.joinedAt,
            bookingsCount,
            authUserId: professorAuth?._id.toString(),
          };
        }),
      );

      const professors = professorsData.filter((p) => p !== null);

      res.json({ professors });
    } catch (error) {
      logger.error('Error listando profesores', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * POST /api/tenant/professors/invite
   * Invitar profesor al tenant
   */
  inviteProfessor = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { email, pricing } = req.body;

      if (!email) {
        res.status(400).json({ error: 'Email es requerido' });
        return;
      }

      // Buscar si el profesor ya existe
      const authUser = await AuthUserModel.findOne({ email });
      let professor;

      if (authUser && authUser.role === 'professor') {
        // Profesor ya existe, obtener su perfil
        professor = await ProfessorModel.findOne({ authUserId: authUser._id });
        if (!professor) {
          res.status(404).json({ error: 'Usuario profesor encontrado pero sin perfil' });
          return;
        }
      } else if (authUser) {
        res.status(409).json({ error: 'El email ya está registrado con otro rol' });
        return;
      } else {
        // Crear nuevo profesor automáticamente
        logger.info('Creando nuevo profesor desde invitación', { email });

        // Extraer nombre del email (parte antes del @) como nombre temporal
        const tempName = email.split('@')[0];

        // Crear AuthUser sin firebaseUid (se asociará cuando el profesor se registre en Firebase)
        const newAuthUser = await AuthUserModel.create({
          email,
          name: tempName,
          role: 'professor',
        });

        // Crear perfil de profesor
        professor = await ProfessorModel.create({
          authUserId: newAuthUser._id,
          name: tempName,
          email,
          phone: '-', // Valor por defecto, el profesor actualizará su teléfono cuando se registre
          specialties: [],
          hourlyRate: 0,
          experienceYears: 0,
        });

        logger.info('Profesor creado exitosamente desde invitación', {
          authUserId: newAuthUser._id.toString(),
          professorId: professor._id.toString(),
        });
      }

      // Agregar profesor al tenant
      const professorTenant = await this.tenantService.addProfessorToTenant(
        professor._id.toString(),
        tenantId,
        pricing,
      );

      // Enviar email de invitación
      const tenant = await TenantModel.findById(tenantId).select('name');
      if (tenant) {
        await this.emailService.sendInvitationEmail(email, tenant.name);
      } else {
        logger.warn('Tenant no encontrado al enviar invitación', { tenantId });
      }

      res.status(201).json({
        id: professorTenant._id.toString(),
        professorId: professor._id.toString(),
        tenantId,
        pricing: professorTenant.pricing,
        isActive: professorTenant.isActive,
        message: 'Profesor agregado al tenant exitosamente',
      });
    } catch (error) {
      const errorMessage = (error as Error).message;
      logger.error('Error invitando profesor', { error: errorMessage, stack: (error as Error).stack });
      if (errorMessage.includes('no encontrado')) {
        res.status(404).json({ error: errorMessage });
      } else if (errorMessage.includes('ya está activo')) {
        res.status(409).json({ error: errorMessage });
      } else {
        res.status(500).json({ error: 'Error interno del servidor', details: errorMessage });
      }
    }
  };

  /**
   * PATCH /api/tenant/professors/:id/activate
   * Activar profesor en el tenant
   */
  activateProfessor = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { id } = req.params; // professorId

      const professor = await ProfessorModel.findById(id);
      if (!professor) {
        res.status(404).json({ error: 'Profesor no encontrado' });
        return;
      }

      const professorTenant = await ProfessorTenantModel.findOne({
        professorId: professor._id,
        tenantId: new Types.ObjectId(tenantId),
      });

      if (!professorTenant) {
        res.status(404).json({ error: 'El profesor no está registrado en este tenant' });
        return;
      }

      professorTenant.isActive = true;
      await professorTenant.save();

      res.json({
        id: professorTenant._id.toString(),
        isActive: professorTenant.isActive,
        message: 'Profesor activado exitosamente',
      });
    } catch (error) {
      logger.error('Error activando profesor', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * PATCH /api/tenant/professors/:id/deactivate
   * Desactivar profesor en el tenant
   */
  deactivateProfessor = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { id } = req.params; // professorId

      const professor = await ProfessorModel.findById(id);
      if (!professor) {
        res.status(404).json({ error: 'Profesor no encontrado' });
        return;
      }

      const professorTenant = await ProfessorTenantModel.findOne({
        professorId: professor._id,
        tenantId: new Types.ObjectId(tenantId),
      });

      if (!professorTenant) {
        res.status(404).json({ error: 'El profesor no está registrado en este tenant' });
        return;
      }

      professorTenant.isActive = false;
      await professorTenant.save();

      res.json({
        id: professorTenant._id.toString(),
        isActive: professorTenant.isActive,
        message: 'Profesor desactivado exitosamente',
      });
    } catch (error) {
      logger.error('Error desactivando profesor', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * PUT /api/tenant/professors/:id
   * Actualizar perfil de profesor
   */
  updateProfessor = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { id } = req.params; // professorId
      const { name, phone, hourlyRate, specialties, pricing } = req.body;

      // 1. Verificar si el profesor pertenece al tenant
      const professorTenant = await ProfessorTenantModel.findOne({
        professorId: new Types.ObjectId(id),
        tenantId: new Types.ObjectId(tenantId),
      });

      if (!professorTenant) {
        res.status(404).json({ error: 'El profesor no está registrado en este tenant' });
        return;
      }

      // 2. Buscar y actualizar el profesor global
      const professor = await ProfessorModel.findById(id);
      if (!professor) {
        res.status(404).json({ error: 'Profesor no encontrado' });
        return;
      }

      if (name !== undefined) professor.name = name;
      if (phone !== undefined) professor.phone = phone;
      if (hourlyRate !== undefined) professor.hourlyRate = hourlyRate;
      if (specialties !== undefined) professor.specialties = specialties;

      await professor.save();

      // 3. Actualizar pricing específico del tenant sise proporciona
      if (pricing !== undefined) {
        professorTenant.pricing = pricing;
        await professorTenant.save();
      }

      // 4. Devolver modelo unificado
      const professorAuth = await AuthUserModel.findById(professor.authUserId).lean();

      const bookingsCount = await BookingModel.countDocuments({
        professorId: professor._id,
        tenantId: new Types.ObjectId(tenantId),
      });

      res.json({
        id: professor._id.toString(),
        name: professor.name,
        email: professor.email,
        phone: professor.phone,
        specialties: professor.specialties,
        hourlyRate: professor.hourlyRate,
        experienceYears: professor.experienceYears,
        pricing: professorTenant.pricing,
        isActive: professorTenant.isActive,
        joinedAt: professorTenant.joinedAt,
        bookingsCount,
        authUserId: professorAuth?._id.toString(),
      });

    } catch (error) {
      logger.error('Error actualizando profesor', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/courts
   * Listar canchas del tenant
   */
  listCourts = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const courts = await CourtModel.find({
        tenantId: new Types.ObjectId(tenantId),
      }).sort({ name: 1 });

      res.json({
        courts: courts.map((court) => ({
          id: court._id.toString(),
          name: court.name,
          type: court.type,
          price: court.price,
          isActive: court.isActive,
          description: court.description,
          features: court.features,
          createdAt: court.createdAt,
          updatedAt: court.updatedAt,
        })),
      });
    } catch (error) {
      logger.error('Error listando canchas', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * POST /api/tenant/courts
   * Crear cancha
   */
  createCourt = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { name, type, price, description, features } = req.body;

      if (!name || !type || price === undefined) {
        res.status(400).json({ error: 'name, type y price son requeridos' });
        return;
      }

      const court = await CourtModel.create({
        tenantId: new Types.ObjectId(tenantId),
        name,
        type,
        price,
        description,
        features: features || [],
        isActive: true,
      });

      res.status(201).json({
        id: court._id.toString(),
        name: court.name,
        type: court.type,
        price: court.price,
        isActive: court.isActive,
        description: court.description,
        features: court.features,
        createdAt: court.createdAt,
      });
    } catch (error) {
      logger.error('Error creando cancha', { error: (error as Error).message });
      const message = (error as Error).message;
      if (message.includes('duplicate key') || message.includes('unique')) {
        res.status(409).json({ error: 'Ya existe una cancha con ese nombre en este tenant' });
      } else {
        res.status(500).json({ error: 'Error interno del servidor' });
      }
    }
  };

  /**
   * PUT /api/tenant/courts/:id
   * Actualizar cancha
   */
  updateCourt = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { id } = req.params;
      const { name, type, price, description, features, isActive } = req.body;

      const court = await CourtModel.findOne({
        _id: id,
        tenantId: new Types.ObjectId(tenantId),
      });

      if (!court) {
        res.status(404).json({ error: 'Cancha no encontrada' });
        return;
      }

      if (name !== undefined) court.name = name;
      if (type !== undefined) court.type = type;
      if (price !== undefined) court.price = price;
      if (description !== undefined) court.description = description;
      if (features !== undefined) court.features = features;
      if (isActive !== undefined) court.isActive = isActive;

      await court.save();

      res.json({
        id: court._id.toString(),
        name: court.name,
        type: court.type,
        price: court.price,
        isActive: court.isActive,
        description: court.description,
        features: court.features,
        updatedAt: court.updatedAt,
      });
    } catch (error) {
      logger.error('Error actualizando cancha', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/analytics/overview
   * Obtener visión general de métricas del centro
   */
  getAnalyticsOverview = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { period = 'month' } = req.query;
      const tenantObjectId = new Types.ObjectId(tenantId);

      // Get date range based on period
      const dateRange = this.getDateRange(period as string);

      // Get metrics
      const metrics = await this.getTenantMetrics(tenantObjectId, dateRange);

      // Get charts
      const charts = await this.getTenantCharts(tenantObjectId, dateRange);

      res.json({
        metrics,
        charts,
        lastUpdated: new Date().toISOString(),
        period: period as string,
      });
    } catch (error) {
      logger.error('Error obteniendo analytics overview', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Helper actual para métricas básicas (legacy)
   * GET /api/tenant/metrics
   */
  getMetrics = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const tenantObjectId = new Types.ObjectId(tenantId);

      const [
        bookingsCount,
        paymentsCount,
        professorsCount,
        studentsCount,
        courtsCount,
        collected,
        receivable,
        studentCredit,
      ] = await Promise.all([
        BookingModel.countDocuments({ tenantId: tenantObjectId }),
        PaymentModel.countDocuments({ tenantId: tenantObjectId }),
        ProfessorTenantModel.countDocuments({ tenantId: tenantObjectId, isActive: true }),
        StudentTenantModel.countDocuments({ tenantId: tenantObjectId, isActive: true }),
        CourtModel.countDocuments({ tenantId: tenantObjectId, isActive: true }),
        this.moneyReportService.getCollected({ tenantId }),
        this.moneyReportService.getReceivable({ tenantId }),
        this.moneyReportService.studentCredit(tenantId),
      ]);

      // Obtener profesores más activos
      const topProfessors = await BookingModel.aggregate([
        { $match: { tenantId: tenantObjectId } },
        { $group: { _id: '$professorId', count: { $sum: 1 } } },
        { $sort: { count: -1 } },
        { $limit: 5 },
        {
          $lookup: {
            from: 'professors',
            localField: '_id',
            foreignField: '_id',
            as: 'professor',
          },
        },
        { $unwind: '$professor' },
        {
          $project: {
            professorId: '$_id',
            professorName: '$professor.name',
            bookingsCount: '$count',
          },
        },
      ]);

      res.json({
        bookings: {
          total: bookingsCount,
        },
        payments: {
          total: paymentsCount,
          revenue: collected.total,
          receivable: receivable.total,
          studentCredit,
        },
        users: {
          professors: professorsCount,
          students: studentsCount,
        },
        courts: {
          total: courtsCount,
        },
        topProfessors,
      });
    } catch (error) {
      logger.error('Error obteniendo métricas del centro', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  // Helper Methods for Analytics

  private getDateRange(period: string): { start: Date; end: Date } {
    const end = new Date();
    const start = new Date();

    switch (period) {
      case 'week':
        start.setDate(end.getDate() - 7);
        break;
      case 'month':
        start.setMonth(end.getMonth() - 1);
        break;
      case 'year':
        start.setFullYear(end.getFullYear() - 1);
        break;
      default:
        start.setMonth(end.getMonth() - 1); // Default to month
    }

    return { start, end };
  }

  private async getTenantMetrics(tenantId: Types.ObjectId, dateRange: { start: Date; end: Date }) {
    const bookings = await BookingModel.find({
      tenantId,
      bookingDate: { $gte: clubNow(dateRange.start), $lte: clubNow(dateRange.end) }
    }).lean();

    const duration = dateRange.end.getTime() - dateRange.start.getTime();
    const previousDateRange = {
      start: new Date(dateRange.start.getTime() - duration),
      end: new Date(dateRange.start.getTime() - 1)
    };

    const [{ total: totalRevenue }, { total: previousRevenue }] = await Promise.all([
      this.moneyReportService.getCollected({ tenantId, range: dateRange }),
      this.moneyReportService.getCollected({ tenantId, range: previousDateRange }),
    ]);
    const revenueChange = previousRevenue === 0 ? 100 : ((totalRevenue - previousRevenue) / previousRevenue) * 100;

    // 3. Other metrics
    const completedBookingsCount = bookings.filter((b: any) => b.status === 'completed').length;

    // Estudiantes activos (con al menos una clase "completada" o "confirmada" en el periodo)
    const activeStudentIds = new Set(
      bookings
        .filter((b: any) => ['completed', 'confirmed'].includes(b.status))
        .map((b: any) => b.studentId.toString())
    );
    const activeStudentsCount = activeStudentIds.size;

    // Tasa de ocupación (Bookings Totales / Slots disponibles teóricos)
    // Estimación simplificada: Asumimos 8 horas diarias * 30 días * numero de canchas
    const courtsCount = await CourtModel.countDocuments({ tenantId, isActive: true });
    // Días en el rango
    const daysInMillis = dateRange.end.getTime() - dateRange.start.getTime();
    const days = Math.ceil(daysInMillis / (1000 * 60 * 60 * 24));

    const totalSlots = courtsCount * days * 10; // Asumiendo 10 slots por día promedio
    const occupancyRate = totalSlots > 0 ? Math.round((bookings.length / totalSlots) * 100) : 0;

    return [
      {
        title: 'Ingresos del Período',
        value: `$${totalRevenue}`,
        change: Math.round(revenueChange),
        icon: 'money',
        color: '#4CAF50',
        isPositive: revenueChange >= 0,
        subtitle: 'vs período anterior'
      },
      {
        title: 'Clases Completadas',
        value: completedBookingsCount.toString(),
        change: null, // Podríamos calcular cambio también
        icon: 'bookings',
        color: '#2196F3',
        isPositive: true,
        subtitle: 'en el período'
      },
      {
        title: 'Estudiantes Activos',
        value: activeStudentsCount.toString(),
        change: null,
        icon: 'students',
        color: '#FF9800',
        isPositive: true,
        subtitle: 'con clases recientes'
      },
      {
        title: 'Tasa de Ocupación',
        value: `${occupancyRate}%`,
        change: null,
        icon: 'occupancy',
        color: '#9C27B0',
        isPositive: true,
        subtitle: 'de capacidad estimada'
      }
    ];
  }

  private async getTenantCharts(tenantId: Types.ObjectId, dateRange: { start: Date; end: Date }) {
    // 1. Revenue Chart (Line)
    const revenueByMonth = new Map<string, number>();
    const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

    const payments = await this.moneyReportService.getCollectedPayments({ tenantId, range: dateRange });

    payments.forEach((payment) => {
      const monthLabel = months[new Date(payment.date).getMonth()];
      const current = revenueByMonth.get(monthLabel) || 0;
      revenueByMonth.set(monthLabel, current + payment.amount);
    });

    const revenueChartData = Array.from(revenueByMonth.entries()).map(([label, value]) => ({
      label,
      value,
      date: new Date().toISOString(),
      color: '#2196F3',
      serviceType: 'all'
    }));

    // 2. Service Type Breakdown (Bar/Pie)
    const bookings = await BookingModel.find({
      tenantId,
      bookingDate: { $gte: clubNow(dateRange.start), $lte: clubNow(dateRange.end) }
    }).lean();

    const serviceTypeMap = new Map<string, number>();
    bookings.forEach((b: any) => {
      const type = b.serviceType === 'individual_class' ? 'Clase Individual' :
        b.serviceType === 'group_class' ? 'Clase Grupal' :
          b.serviceType === 'court_rental' ? 'Alquiler Cancha' : b.serviceType;
      const current = serviceTypeMap.get(type) || 0;
      serviceTypeMap.set(type, current + 1);
    });

    const serviceTypeChartData = Array.from(serviceTypeMap.entries()).map(([label, value]) => ({
      label,
      value
    }));

    return [
      {
        title: 'Ingresos',
        type: 'line',
        data: revenueChartData,
        xAxisLabel: 'Periodo',
        yAxisLabel: 'Ingresos ($)',
        description: 'Evolución de ingresos del centro'
      },
      {
        title: 'Servicios',
        type: 'bar', // or donut
        data: serviceTypeChartData,
        xAxisLabel: 'Tipo de Servicio',
        yAxisLabel: 'Cantidad',
        description: 'Distribución por tipo de servicio'
      }
    ];
  }


  /**
   * GET /api/tenant/bookings
   * Listar todas las reservas del tenant con filtros
   */
  listBookings = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const {
        status,
        from,
        to,
        courtId,
        professorId,
        studentId,
        serviceType,
        search,
        page = '1',
        limit = '20',
      } = (req.query || {}) as any;

      const tenantObjectId = new Types.ObjectId(tenantId);

      // Construir filtro
      const filter: any = { tenantId: tenantObjectId };

      // Si hay búsqueda, encontrar primero IDs de estudiantes que coincidan
      if (search) {
        const Student = require('../../infrastructure/database/models/StudentModel').StudentModel;
        const matchingStudents = await Student.find({
          $or: [
            { name: { $regex: search, $options: 'i' } },
            { email: { $regex: search, $options: 'i' } }
          ]
        }).select('_id');

        const studentIds = matchingStudents.map((s: any) => s._id);
        filter.studentId = { $in: studentIds };
      }

      if (status) {
        filter.status = status;
      }

      if (serviceType) {
        filter.serviceType = serviceType;
      }

      if (courtId) {
        filter.courtId = new Types.ObjectId(courtId as string);
      }

      if (professorId) {
        filter.professorId = new Types.ObjectId(professorId as string);
      }

      if (studentId) {
        filter.studentId = new Types.ObjectId(studentId as string);
      }

      // Filtro de fecha
      if (from || to) {
        filter.bookingDate = {};
        if (from) {
          filter.bookingDate.$gte = new Date(from as string);
        }
        if (to) {
          filter.bookingDate.$lte = new Date(to as string);
        }
      }

      const pageNum = parseInt(page as string, 10);
      const limitNum = parseInt(limit as string, 10);
      const skip = (pageNum - 1) * limitNum;

      const [bookings, total] = await Promise.all([
        BookingModel.find(filter)
          .populate('courtId', 'name type')
          .populate('professorId', 'name email')
          .populate('studentId', 'name email phone')
          .populate('scheduleId', 'date startTime endTime')
          .sort({ bookingDate: -1, createdAt: -1 })
          .skip(skip)
          .limit(limitNum)
          .lean(),
        BookingModel.countDocuments(filter),
      ]);

      const formattedBookings = bookings.map((booking) => {
        const court = booking.courtId as any;
        const professor = booking.professorId as any;
        const student = booking.studentId as any;
        const schedule = booking.scheduleId as any;

        // Para court_rental sin schedule, usar bookingDate y endTime del booking
        // Para clases con schedule, usar startTime y endTime del schedule
        const startTime = schedule?.startTime || booking.bookingDate;
        const endTime = schedule?.endTime || booking.endTime;

        return {
          id: booking._id.toString(),
          date: schedule?.date || booking.bookingDate,
          startTime: startTime,
          endTime: endTime,
          court: court
            ? {
              id: court._id.toString(),
              name: court.name,
              type: court.type,
            }
            : null,
          professor: professor
            ? {
              id: professor._id.toString(),
              name: professor.name,
              email: professor.email,
            }
            : null,
          student: student ? {
            id: student._id.toString(),
            name: student.name,
            email: student.email,
            phone: student.phone,
          } : {
            id: booking.studentId.toString(),
            name: 'Estudiante no encontrado',
            email: '-',
            phone: '-',
          },
          serviceType: booking.serviceType,
          status: booking.status,
          price: booking.price,
          notes: booking.notes,
          createdAt: booking.createdAt,
          updatedAt: booking.updatedAt,
        };
      });

      // Populate payment status for each booking
      const bookingsWithPaymentStatus = await Promise.all(formattedBookings.map(async (booking) => {
        const payment = await PaymentModel.findOne({ bookingId: new Types.ObjectId(booking.id), status: 'paid' });
        return {
          ...booking,
          paymentStatus: payment ? 'paid' : 'pending'
        };
      }));

      res.json({
        bookings: bookingsWithPaymentStatus,
        pagination: {
          page: pageNum,
          limit: limitNum,
          total,
          totalPages: Math.ceil(total / limitNum),
        },
      });
    } catch (error) {
      logger.error('Error listando reservas', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/bookings/calendar
   * Vista de calendario de reservas
   */
  getBookingCalendar = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { from, to, courtId } = req.query;

      if (!from || !to) {
        res.status(400).json({ error: 'Parámetros from y to son requeridos' });
        return;
      }

      const tenantObjectId = new Types.ObjectId(tenantId);

      const filter: any = {
        tenantId: tenantObjectId,
        bookingDate: {
          $gte: new Date(from as string),
          $lte: new Date(to as string),
        },
        status: { $in: ['pending', 'confirmed'] }, // Solo reservas activas
      };

      if (courtId) {
        filter.courtId = new Types.ObjectId(courtId as string);
      }

      const bookings = await BookingModel.find(filter)
        .populate('courtId', 'name type')
        .populate('professorId', 'name')
        .populate('studentId', 'name')
        .populate('scheduleId', 'date startTime endTime')
        .sort({ bookingDate: 1 })
        .lean();

      // Agrupar por fecha
      const calendarData: { [key: string]: any[] } = {};

      bookings.forEach((booking) => {
        const schedule = booking.scheduleId as any;
        const date = schedule?.date || booking.bookingDate;
        const dateKey = new Date(date).toISOString().split('T')[0];

        if (!calendarData[dateKey]) {
          calendarData[dateKey] = [];
        }

        const court = booking.courtId as any;
        const professor = booking.professorId as any;
        const student = booking.studentId as any;

        // Para court_rental sin schedule, usar bookingDate y endTime del booking
        // Para clases con schedule, usar startTime y endTime del schedule
        const startTime = schedule?.startTime || booking.bookingDate;
        const endTime = schedule?.endTime || booking.endTime;

        calendarData[dateKey].push({
          id: booking._id.toString(),
          startTime: startTime,
          endTime: endTime,
          courtName: court?.name,
          courtType: court?.type,
          professorName: professor?.name,
          studentName: student?.name,
          serviceType: booking.serviceType,
          status: booking.status,
          price: booking.price,
        });
      });

      res.json({ calendar: calendarData });
    } catch (error) {
      logger.error('Error obteniendo calendario de reservas', {
        error: (error as Error).message,
      });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/bookings/:id
   * Obtener detalles completos de una reserva
   */
  getBookingDetails = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { id } = req.params;

      const booking = await BookingModel.findOne({
        _id: id,
        tenantId: new Types.ObjectId(tenantId),
      })
        .populate('courtId')
        .populate('professorId')
        .populate('studentId')
        .populate('scheduleId')
        .lean();

      if (!booking) {
        res.status(404).json({ error: 'Reserva no encontrada' });
        return;
      }

      // Buscar pago asociado
      const payment = await PaymentModel.findOne({
        tenantId: new Types.ObjectId(tenantId),
        studentId: booking.studentId,
        // Buscar pagos cercanos a la fecha de la reserva
        date: {
          $gte: new Date(booking.createdAt.getTime() - 24 * 60 * 60 * 1000), // 1 día antes
          $lte: new Date(booking.createdAt.getTime() + 24 * 60 * 60 * 1000), // 1 día después
        },
      }).lean();

      const court = booking.courtId as any;
      const professor = booking.professorId as any;
      const student = booking.studentId as any;
      const schedule = booking.scheduleId as any;

      // Para court_rental sin schedule, usar bookingDate y endTime del booking
      // Para clases con schedule, usar startTime y endTime del schedule
      const startTime = schedule?.startTime || booking.bookingDate;
      const endTime = schedule?.endTime || booking.endTime;

      res.json({
        id: booking._id.toString(),
        date: schedule?.date || booking.bookingDate,
        startTime: startTime,
        endTime: endTime,
        court: court
          ? {
            id: court._id.toString(),
            name: court.name,
            type: court.type,
            price: court.price,
            description: court.description,
            features: court.features,
          }
          : null,
        professor: professor
          ? {
            id: professor._id.toString(),
            name: professor.name,
            email: professor.email,
            phone: professor.phone,
            specialties: professor.specialties,
          }
          : null,
        student: student ? {
          id: student._id.toString(),
          name: student.name,
          email: student.email,
          phone: student.phone,
        } : {
          id: booking.studentId.toString(),
          name: 'Estudiante no encontrado',
          email: '-',
          phone: '-',
        },
        serviceType: booking.serviceType,
        status: booking.status,
        price: booking.price,
        notes: booking.notes,
        payment: payment
          ? {
            id: payment._id.toString(),
            amount: payment.amount,
            method: payment.method,
            date: payment.date,
            status: payment.status,
          }
          : null,
        createdAt: booking.createdAt,
        updatedAt: booking.updatedAt,
      });
    } catch (error) {
      logger.error('Error obteniendo detalles de reserva', {
        error: (error as Error).message,
      });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * PATCH /api/tenant/bookings/:id/confirm
   * Confirmar una reserva y registrar pago manual (especialmente para court_rental)
   */
  confirmBooking = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      const userId = req.user?.id;

      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { id } = req.params;
      const params = ResourceIdParamsSchema.safeParse(req.params);
      if (!params.success) {
        sendValidationError(res, params.error);
        return;
      }
      const body = ConfirmBookingBodySchema.safeParse(req.body ?? {});
      if (!body.success) {
        sendValidationError(res, body.error);
        return;
      }
      const { paymentStatus, method, note } = body.data;
      const collection = paymentStatus === 'paid' ? { method, note, collectedBy: userId } : {};

      const booking = await BookingModel.findOne({
        _id: id,
        tenantId: new Types.ObjectId(tenantId),
      });

      if (!booking) {
        res.status(404).json({ error: 'Reserva no encontrada' });
        return;
      }

      if (booking.status as string === 'cancelled') {
        res.status(400).json({ error: 'No se puede cobrar una reserva cancelada' });
        return;
      }

      // 1. Actualizar estado de la reserva
      booking.status = 'confirmed';
      await booking.save();

      // Actualizar estado del horario si existe
      if (booking.scheduleId) {
        await ScheduleModel.findByIdAndUpdate(booking.scheduleId, { status: 'confirmed' });
      }

      // 2. Manejo de pago (Crear nuevo o actualizar el pendiente existente)
      const existingPayment = await PaymentModel.findOne({ bookingId: booking._id });

      if (existingPayment && existingPayment.status === 'paid') {
        res.status(400).json({ error: 'La reserva ya tiene un pago registrado' });
        return;
      }

      let payment = existingPayment;
      const balanceBefore = await this.balanceService.calculateBalance(booking.studentId, booking.tenantId);
      let collected = false;

      if (existingPayment) {
        // Si el pago ya estaba pendiente, lo marcamos como pagado
        if (existingPayment.status !== 'paid' && paymentStatus === 'paid') {
          existingPayment.status = 'paid';
          existingPayment.date = new Date();
          existingPayment.description = `Pago confirmado por admin (era pendiente): ${booking.serviceType}`;
          existingPayment.professorId = existingPayment.professorId ?? booking.professorId;
          existingPayment.set(collection);
          await existingPayment.save();
          collected = true;

          // IMPORTANTE: NO sumar balance aquí porque:
          // 1. El BookingService SIEMPRE descuenta el balance al crear el booking (crea deuda)
          // 2. El Payment 'cash' solo cancela la deuda en el cálculo del BalanceService
          // 3. Si sumamos aquí, estaríamos dando crédito adicional cuando solo deberíamos cancelar la deuda
          // El BalanceService calculará correctamente: Recargas - Deudas - Gastos wallet + Pagos recibidos
          // Donde el Payment 'cash' cuenta como "Pago recibido" y cancela la deuda del booking
        }
      } else if (booking.price > 0) {
        // Si no hay pago, verificar si ya existe uno con método 'wallet' (pagado con saldo)
        // Si existe Payment con wallet, no crear otro ni sumar balance
        const walletPayment = await PaymentModel.findOne({
          bookingId: booking._id,
          method: 'wallet',
          status: 'paid'
        });

        if (!walletPayment) {
          // No existe Payment con wallet, crear uno nuevo (pago manual al profesor)
          payment = await PaymentModel.create({
            studentId: booking.studentId,
            tenantId: booking.tenantId,
            bookingId: booking._id,
            professorId: booking.professorId,
            amount: booking.price,
            date: new Date(),
            status: paymentStatus,
            method: 'cash',
            ...collection,
            description: `Pago manual confirmado por admin: ${booking.serviceType}`
          });
          collected = paymentStatus === 'paid';

          // IMPORTANTE: NO sumar balance aquí porque:
          // 1. El BookingService SIEMPRE descuenta el balance al crear el booking (crea deuda)
          // 2. El Payment 'cash' solo cancela la deuda en el cálculo del BalanceService
          // 3. Si sumamos aquí, estaríamos dando crédito adicional cuando solo deberíamos cancelar la deuda
          // El BalanceService calculará correctamente: Recargas - Deudas - Gastos wallet
          // Donde el Payment 'cash' cancela la deuda del booking (lo remueve del cálculo de deudas)
        } else {
          // Ya existe Payment con wallet, no hacer nada (ya está pagada con saldo)
          payment = walletPayment;
          logger.info('Booking already has wallet payment, skipping manual payment creation', {
            bookingId: id,
            paymentId: walletPayment._id.toString()
          });
        }
      }

      if (collected && payment) {
        await this.balanceService.recordManualCollection(payment, balanceBefore, userId);
      } else {
        await this.balanceService.syncBalance(booking.studentId, booking.tenantId);
      }

      logger.info('Reserva confirmada por tenant admin', {
        bookingId: id,
        tenantId,
        confirmedBy: userId,
        paymentId: payment?._id
      });

      res.json({
        success: true,
        data: {
          bookingId: booking._id.toString(),
          status: booking.status,
          paymentStatus: payment?.status,
          method: payment?.method,
          note: payment?.note ?? null,
        },
        message: 'Reserva confirmada',
      });
    } catch (error) {
      logger.error('Error confirmando reserva', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * PATCH /api/tenant/bookings/:id/cancel
   * Cancelar una reserva: el admin siempre devuelve lo pagado al saldo del estudiante.
   */
  cancelBooking = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ success: false, message: 'Tenant ID requerido' });
        return;
      }

      if (!req.user?.id) {
        res.status(401).json({ success: false, message: 'No autenticado' });
        return;
      }

      const params = BookingIdParamsSchema.safeParse(req.params);
      if (!params.success) {
        sendValidationError(res, params.error);
        return;
      }
      const body = CancelBookingBodySchema.safeParse(req.body ?? {});
      if (!body.success) {
        sendValidationError(res, body.error);
        return;
      }

      const result = await this.cancelBookingUseCase.execute({
        bookingId: params.data.id,
        tenantId,
        actor: { type: 'admin' },
        reason: body.data.reason ?? undefined,
      });

      res.json({ success: true, data: result, message: 'Reserva cancelada exitosamente' });
    } catch (error) {
      sendCancellationError(res, error, logger);
    }
  };

  rescheduleBooking = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { id } = req.params;
      const {
        startTime: startTimeStr,
        endTime: endTimeStr,
        courtId: courtIdStr,
      } = req.body;

      if (!startTimeStr || !endTimeStr) {
        res.status(400).json({ error: 'startTime y endTime son requeridos' });
        return;
      }

      const newStartTime = new Date(startTimeStr);
      const newEndTime = new Date(endTimeStr);

      if (isNaN(newStartTime.getTime()) || isNaN(newEndTime.getTime())) {
        res.status(400).json({ error: 'Fechas inválidas' });
        return;
      }

      if (newEndTime <= newStartTime) {
        res.status(400).json({ error: 'endTime debe ser posterior a startTime' });
        return;
      }

      const newCourtId = courtIdStr
        ? new Types.ObjectId(courtIdStr)
        : undefined;

      const booking = await this.bookingService.rescheduleBooking(
        new Types.ObjectId(tenantId),
        new Types.ObjectId(id),
        newStartTime,
        newEndTime,
        newCourtId
      );

      res.json({
        id: booking._id.toString(),
        startTime: booking.bookingDate,
        endTime: booking.endTime,
        message: 'Reserva reprogramada exitosamente',
      });
    } catch (error) {
      const msg = (error as Error).message;
      logger.error('Error reprogramando reserva', { error: msg });
      if (error instanceof BookingConflictError) {
        res.status(409).json({ success: false, message: msg, error: msg });
        return;
      }
      const status = msg.includes('encontrada') || msg.includes('inválidas') ? 404 : msg.includes('ocupado') ? 409 : 500;
      res.status(status).json({ error: msg });
    }
  };

  /**
   * GET /api/tenant/bookings/stats
   * Obtener estadísticas de reservas
   */
  getBookingStats = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { from, to } = (req.query || {}) as any;

      const tenantObjectId = new Types.ObjectId(tenantId);

      const filter: any = { tenantId: tenantObjectId };

      // Filtro de fecha
      if (from || to) {
        filter.bookingDate = {};
        if (from) {
          filter.bookingDate.$gte = new Date(from as string);
        }
        if (to) {
          filter.bookingDate.$lte = new Date(to as string);
        }
      }

      // Estadísticas por estado
      const statusStats = await BookingModel.aggregate([
        { $match: filter },
        {
          $group: {
            _id: '$status',
            count: { $sum: 1 },
            revenue: { $sum: '$price' },
          },
        },
      ]);

      // Estadísticas por cancha
      const courtStats = await BookingModel.aggregate([
        { $match: { ...filter, courtId: { $exists: true, $ne: null } } },
        {
          $group: {
            _id: '$courtId',
            count: { $sum: 1 },
            revenue: { $sum: '$price' },
          },
        },
        { $sort: { count: -1 } },
        { $limit: 10 },
        {
          $lookup: {
            from: 'courts',
            localField: '_id',
            foreignField: '_id',
            as: 'court',
          },
        },
        { $unwind: '$court' },
        {
          $project: {
            courtId: '$_id',
            courtName: '$court.name',
            courtType: '$court.type',
            bookingsCount: '$count',
            revenue: '$revenue',
          },
        },
      ]);

      // Estadísticas por profesor
      const professorStats = await BookingModel.aggregate([
        { $match: { ...filter, professorId: { $exists: true, $ne: null } } },
        {
          $group: {
            _id: '$professorId',
            count: { $sum: 1 },
            revenue: { $sum: '$price' },
          },
        },
        { $sort: { count: -1 } },
        { $limit: 10 },
        {
          $lookup: {
            from: 'professors',
            localField: '_id',
            foreignField: '_id',
            as: 'professor',
          },
        },
        { $unwind: '$professor' },
        {
          $project: {
            professorId: '$_id',
            professorName: '$professor.name',
            bookingsCount: '$count',
            revenue: '$revenue',
          },
        },
      ]);

      // Estadísticas por tipo de servicio
      const serviceTypeStats = await BookingModel.aggregate([
        { $match: filter },
        {
          $group: {
            _id: '$serviceType',
            count: { $sum: 1 },
            revenue: { $sum: '$price' },
          },
        },
      ]);

      // Total general
      const totalStats = await BookingModel.aggregate([
        { $match: filter },
        {
          $group: {
            _id: null,
            total: { $sum: 1 },
            totalRevenue: { $sum: '$price' },
            averagePrice: { $avg: '$price' },
          },
        },
      ]);

      // Corrección Dashboard Stats: Usar PaymentModel filtrado
      const paymentFilter: any = {
        tenantId: tenantObjectId,
        status: 'paid',
        method: { $ne: 'wallet' }
      };
      if (from || to) {
        paymentFilter.date = {};
        if (from) paymentFilter.date.$gte = new Date(from as string);
        if (to) paymentFilter.date.$lte = new Date(to as string);
      }
      const paymentStats = await PaymentModel.aggregate([
        { $match: paymentFilter },
        { $group: { _id: null, totalRevenue: { $sum: '$amount' } } }
      ]);

      const realRevenue = paymentStats[0]?.totalRevenue || 0; // Ingresos Reales (Caja) - Se mantiene calculado por si se necesita futuro
      const salesVolume = totalStats[0]?.totalRevenue || 0;   // Ventas Totales (Facturación)

      const stats = totalStats[0] || { total: 0, totalRevenue: 0, averagePrice: 0 };
      // CAMBIO CLAVE: Para este reporte de "Facturación", el usuario quiere ver VENTAS.
      // Asignamos el volumen de ventas al campo que el frontend consume (totalRevenue).
      stats.totalRevenue = salesVolume;
      // stats.totalSales = salesVolume; // Eliminado por reversión de frontend

      // Tendencia de ingresos (confirmadas + completadas)
      const revenueTrend = await BookingModel.aggregate([
        {
          $match: {
            ...filter,
            status: { $in: ['confirmed', 'completed'] },
          },
        },
        {
          $project: {
            price: 1,
            date: { $ifNull: ['$bookingDate', '$createdAt'] },
          },
        },
        {
          $group: {
            _id: {
              $dateToString: { format: '%Y-%m-%d', date: '$date' },
            },
            revenue: { $sum: '$price' },
          },
        },
        { $sort: { _id: 1 } },
      ]);

      // Ingresos por canal (recarga vs pago directo)
      const transactionsFilter: any = {
        tenantId: tenantObjectId,
        status: 'APPROVED',
      };
      if (from || to) {
        transactionsFilter.createdAt = {};
        if (from) {
          transactionsFilter.createdAt.$gte = new Date(from as string);
        }
        if (to) {
          const endDate = new Date(to as string);
          endDate.setHours(23, 59, 59, 999);
          transactionsFilter.createdAt.$lte = endDate;
        }
      }

      const channelStats = await TransactionModel.aggregate([
        { $match: transactionsFilter },
        {
          $addFields: {
            hasBookingInfo: {
              $cond: [
                { $ifNull: ['$metadata.bookingInfo', false] },
                true,
                false,
              ],
            },
          },
        },
        {
          $group: {
            _id: '$hasBookingInfo',
            total: { $sum: '$amount' },
          },
        },
      ]);

      const directRevenue =
        channelStats.find((item: any) => item._id === true)?.total ?? 0;
      const walletRevenue =
        channelStats.find((item: any) => item._id === false)?.total ?? 0;

      // ========== CÁLCULO DE OCUPACIÓN Y TENDENCIA ==========
      let occupancy = null;

      try {
        // Obtener tenant para acceder a operatingHours
        const tenant = await TenantModel.findById(tenantObjectId);

        if (tenant && tenant.config?.operatingHours?.schedule) {
          const operatingSchedule = tenant.config.operatingHours.schedule;

          // Obtener canchas activas
          const activeCourts = await CourtModel.countDocuments({
            tenantId: tenantObjectId,
            isActive: true,
          });

          if (activeCourts > 0 && operatingSchedule.length > 0) {
            // Función auxiliar para calcular ocupación en un rango de fechas
            const calculateOccupancy = async (fromDate: Date, toDate: Date): Promise<number> => {
              // Calcular minutos disponibles totales
              let totalAvailableMinutes = 0;
              const currentDate = new Date(fromDate);

              while (currentDate <= toDate) {
                const dayOfWeek = currentDate.getDay();
                const daySchedule = operatingSchedule.find((s: any) => s.dayOfWeek === dayOfWeek);

                if (daySchedule) {
                  const [openHour, openMinute] = daySchedule.open.split(':').map(Number);
                  const [closeHour, closeMinute] = daySchedule.close.split(':').map(Number);
                  const dailyMinutes = (closeHour * 60 + closeMinute) - (openHour * 60 + openMinute);
                  totalAvailableMinutes += dailyMinutes * activeCourts;
                }

                currentDate.setDate(currentDate.getDate() + 1);
              }

              // Calcular minutos ocupados
              const bookingsInRange = await BookingModel.find({
                tenantId: tenantObjectId,
                status: { $in: ['pending', 'confirmed', 'completed'] },
                bookingDate: { $gte: fromDate, $lte: toDate },
              }).lean();

              let totalBookedMinutes = 0;
              for (const booking of bookingsInRange) {
                const startTime = booking.bookingDate;
                const endTime = booking.endTime;

                if (startTime && endTime) {
                  const duration = (endTime.getTime() - startTime.getTime()) / (1000 * 60);
                  if (duration > 0) {
                    totalBookedMinutes += duration;
                  }
                }
              }

              // Calcular porcentaje
              if (totalAvailableMinutes > 0) {
                return Math.min((totalBookedMinutes / totalAvailableMinutes) * 100, 100);
              }
              return 0;
            };

            // Calcular ocupación actual
            const currentFrom = from ? new Date(from as string) : clubNow();
            const currentTo = to ? new Date(to as string) : clubNow();
            const currentPercentage = await calculateOccupancy(currentFrom, currentTo);

            // Calcular ocupación de la semana anterior
            const previousFrom = new Date(currentFrom);
            previousFrom.setDate(previousFrom.getDate() - 7);
            const previousTo = new Date(currentTo);
            previousTo.setDate(previousTo.getDate() - 7);
            const previousPercentage = await calculateOccupancy(previousFrom, previousTo);

            // Determinar tendencia
            let trend: 'up' | 'down' | 'stable' = 'stable';
            const difference = currentPercentage - previousPercentage;

            if (difference > 5) {
              trend = 'up';
            } else if (difference < -5) {
              trend = 'down';
            }

            occupancy = {
              currentPercentage: Math.round(currentPercentage * 10) / 10,
              previousPercentage: Math.round(previousPercentage * 10) / 10,
              trend,
            };
          }
        }
      } catch (occupancyError) {
        logger.error('Error calculando ocupación', {
          error: (occupancyError as Error).message,
        });
        // No fallar el endpoint completo si falla el cálculo de ocupación
      }
      // ========== FIN CÁLCULO DE OCUPACIÓN ==========

      res.json({
        total: stats.total,
        totalRevenue: stats.totalRevenue,
        averagePrice: stats.averagePrice,
        byStatus: statusStats.reduce((acc: any, item: any) => {
          acc[item._id] = {
            count: item.count,
            revenue: item.revenue,
          };
          return acc;
        }, {}),
        byServiceType: serviceTypeStats.reduce((acc: any, item: any) => {
          acc[item._id] = {
            count: item.count,
            revenue: item.revenue,
          };
          return acc;
        }, {}),
        topCourts: courtStats,
        topProfessors: professorStats,
        revenueTrend: revenueTrend.map((item: any) => ({
          date: item._id,
          revenue: item.revenue,
        })),
        walletRevenue,
        directRevenue,
        occupancy,
      });
    } catch (error) {
      logger.error('Error obteniendo estadísticas de reservas', {
        error: (error as Error).message,
      });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/students
   * Listar estudiantes del tenant con búsqueda y paginación
   */
  listStudents = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { search, page = '1', limit = '20' } = (req.query || {}) as any;
      const skip = (parseInt(page) - 1) * parseInt(limit);

      const query: any = { tenantId: new Types.ObjectId(tenantId) };

      // Si hay búsqueda, primero buscamos estudiantes por nombre/email
      if (search) {
        const studentIds = await StudentModel.find({
          $or: [
            { name: { $regex: search, $options: 'i' } },
            { email: { $regex: search, $options: 'i' } },
          ],
        }).distinct('_id');
        query.studentId = { $in: studentIds };
      }

      const [students, total] = await Promise.all([
        StudentTenantModel.find(query)
          .populate('studentId')
          .sort({ joinedAt: -1 })
          .skip(skip)
          .limit(parseInt(limit)),
        StudentTenantModel.countDocuments(query),
      ]);

      res.json({
        students: students
          .filter((st: any) => st.studentId)
          .map((st: any) => ({
            id: st.studentId._id,
            name: st.studentId.name,
            email: st.studentId.email,
            phone: st.studentId.phone,
            membershipType: st.studentId.membershipType,
            balance: st.balance,
            isActive: st.isActive,
            joinedAt: st.joinedAt,
          })),
        pagination: {
          total,
          page: parseInt(page),
          limit: parseInt(limit),
          pages: Math.ceil(total / parseInt(limit)),
        },
      });
    } catch (error) {
      logger.error('Error listando estudiantes', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/students/:id
   * Obtener detalles de un estudiante
   */
  getStudentDetails = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      const { id } = req.params;

      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const relation = await StudentTenantModel.findOne({
        tenantId: new Types.ObjectId(tenantId),
        studentId: new Types.ObjectId(id),
      }).populate('studentId');

      if (!relation || !relation.studentId) {
        res.status(404).json({ error: 'Estudiante no encontrado en este centro' });
        return;
      }

      // Obtener últimas 5 reservas
      const recentBookings = await BookingModel.find({
        tenantId: new Types.ObjectId(tenantId),
        studentId: new Types.ObjectId(id),
      })
        .sort({ createdAt: -1 })
        .limit(5)
        .populate('courtId')
        .populate('professorId');

      const student = relation.studentId as any;

      // Calculate balance from source of truth (Payments and Bookings) per tenant
      const calculatedBalance = await this.balanceService.getBalance(
        new Types.ObjectId(id),
        new Types.ObjectId(tenantId),
        false // Don't sync cache, just calculate
      );

      res.json({
        id: student._id,
        name: student.name,
        email: student.email,
        phone: student.phone,
        membershipType: student.membershipType,
        balance: calculatedBalance, // Calculated from source of truth
        isActive: relation.isActive,
        joinedAt: relation.joinedAt,
        recentBookings: recentBookings.map((b: any) => ({
          id: b._id,
          date: b.bookingDate,
          serviceType: b.serviceType,
          status: b.status,
          price: b.price,
          court: b.courtId ? {
            id: b.courtId._id,
            name: b.courtId.name,
            type: b.courtId.type || 'tennis'
          } : null,
          professor: b.professorId ? {
            id: b.professorId._id,
            name: b.professorId.name,
            email: b.professorId.email || ''
          } : null,
        })),
      });
    } catch (error) {
      logger.error('Error obteniendo detalles de estudiante', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * PATCH /api/tenant/students/:id/balance
   * Ajustar balance de un estudiante
   */
  listStudentBalanceMovements = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ success: false, message: 'Tenant ID requerido' });
        return;
      }

      const params = ResourceIdParamsSchema.safeParse(req.params);
      if (!params.success) {
        sendValidationError(res, params.error);
        return;
      }
      const query = BalanceMovementsQuerySchema.safeParse(req.query);
      if (!query.success) {
        sendValidationError(res, query.error);
        return;
      }
      const { id } = params.data;

      const relation = await StudentTenantModel.findOne({
        tenantId: new Types.ObjectId(tenantId),
        studentId: new Types.ObjectId(id),
      });
      if (!relation) {
        res.status(404).json({ success: false, message: 'Estudiante no encontrado en este centro' });
        return;
      }

      const data = await this.balanceService.listMovements({ ...query.data, tenantId, studentId: id }, 'admin');
      res.json({ success: true, data, message: 'Movimientos de saldo' });
    } catch (error) {
      logger.error('Error listando movimientos de saldo', { error: (error as Error).message });
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };

  updateStudentBalance = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;

      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const params = ResourceIdParamsSchema.safeParse(req.params);
      if (!params.success) {
        sendValidationError(res, params.error);
        return;
      }
      const body = UpdateStudentBalanceBodySchema.safeParse(req.body ?? {});
      if (!body.success) {
        sendValidationError(res, body.error);
        return;
      }
      const { id } = params.data;

      const relation = await StudentTenantModel.findOne({
        tenantId: new Types.ObjectId(tenantId),
        studentId: new Types.ObjectId(id),
      });

      if (!relation) {
        res.status(404).json({ error: 'Estudiante no encontrado en este centro' });
        return;
      }

      const { newBalance, movement } = await this.balanceService.recordAdjustment({
        ...body.data,
        studentId: id,
        tenantId,
        createdBy: req.user?.id,
      });

      logger.info('Balance actualizado', { tenantId, studentId: id, movementId: movement.id });

      const { tenantId: _tenantId, createdBy: _createdBy, ...publicMovement } = movement;

      res.json({
        success: true,
        data: { studentId: id, newBalance, movement: publicMovement },
        message: 'Balance actualizado exitosamente',
        studentId: id,
        newBalance,
      });
    } catch (error) {
      logger.error('Error actualizando balance', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/reports/debts
   * Reporte de deudas (estudiantes con balance negativo o pagos pendientes)
   * Optimizado con cálculo masivo (Lead Architect refactor)
   */
  getDebtReport = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const { search } = req.query;
      let studentFilter: any = {};
      let searchStudentIds: Types.ObjectId[] | undefined;

      // 1. Manejo de búsqueda
      if (search && typeof search === 'string' && search.trim() !== '') {
        const searchRegex = new RegExp(search.trim(), 'i');
        const matchingStudents = await StudentModel.find({
          $or: [
            { name: searchRegex },
            { email: searchRegex }
          ]
        }).select('_id');

        searchStudentIds = matchingStudents.map(s => s._id);
        studentFilter = { studentId: { $in: searchStudentIds } };
      }

      // 2. Obtener balances masivos (O(1) database call instead of O(N))
      // Esto resuelve el problema de rendimiento N+1
      const balancesMap = await this.balanceService.getBulkBalances(tenantId);

      // 3. Obtener registros de StudentTenant y Pagos Pendientes
      // Solo traemos los que coincidan con la búsqueda (si existe)
      const [studentTenants, pendingPayments] = await Promise.all([
        StudentTenantModel.find({
          tenantId: new Types.ObjectId(tenantId),
          ...studentFilter
        }).populate('studentId', 'name email phone'),
        PaymentModel.find({
          tenantId: new Types.ObjectId(tenantId),
          status: 'pending',
          ...studentFilter
        }).populate('studentId', 'name email')
      ]);

      // 4. Construir el mapa de deudas (Business Logic delegada al mapa de balances)
      const debtMap = new Map<string, any>();

      for (const st of studentTenants) {
        if (!st.studentId) continue;
        const sId = (st.studentId as any)._id.toString();
        const calculatedBalance = balancesMap.get(sId) || 0;

        // Solo incluir estudiantes con balance negativo (deuda)
        if (calculatedBalance < 0) {
          debtMap.set(sId, {
            studentId: sId,
            name: (st.studentId as any).name,
            email: (st.studentId as any).email,
            phone: (st.studentId as any).phone,
            balance: calculatedBalance,
            pendingPaymentsAmount: 0,
            totalDebt: Math.abs(calculatedBalance),
          });
        }
      }

      // Procesar pagos pendientes (información adicional sobre deudas "en proceso")
      pendingPayments.forEach((p: any) => {
        if (!p.studentId) return;
        const sId = p.studentId._id.toString();

        if (debtMap.has(sId)) {
          const entry = debtMap.get(sId);
          entry.pendingPaymentsAmount += p.amount;
        } else {
          // Si no tiene balance negativo pero si pagos pendientes, también es deudor
          debtMap.set(sId, {
            studentId: sId,
            name: p.studentId.name,
            email: p.studentId.email,
            phone: p.studentId.phone || '',
            balance: 0,
            pendingPaymentsAmount: p.amount,
            totalDebt: p.amount,
          });
        }
      });

      const reportItems = Array.from(debtMap.values()).sort((a, b) => b.totalDebt - a.totalDebt);

      const totalBalanceDebt = Math.abs(reportItems.reduce((sum, d) => sum + (d.balance < 0 ? d.balance : 0), 0));
      const totalPendingAmount = pendingPayments.reduce((sum, p) => sum + p.amount, 0);
      const totalDebt = reportItems.reduce((sum, d) => sum + d.totalDebt, 0);

      res.json({
        summary: {
          totalDebt,
          debtByBalance: totalBalanceDebt,
          debtByPendingPayments: totalPendingAmount,
          debtorCount: debtMap.size,
        },
        debtors: reportItems,
      });
    } catch (error) {
      logger.error('Error generando reporte de deudas optimizado', {
        error: (error as Error).message,
        tenantId: req.tenantId
      });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/tenant/reports/day-summary
   * Resumen del día actual del club con la cifra única de dinero (005)
   */
  getDaySummary = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido' });
        return;
      }

      const summary = await this.getDaySummaryUseCase.execute(tenantId);
      res.json(summary);
    } catch (error) {
      logger.error('Error obteniendo resumen del día', { error: (error as Error).message });
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  getJoinCode = async (req: Request, res: Response) => {
    try {
      const code = await this.tenantService.getJoinCode(req.tenantId as string);
      res.json({ success: true, data: { code } });
    } catch (error) {
      logger.error('Error obteniendo código del club', { error: (error as Error).message });
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };

  regenerateJoinCode = async (req: Request, res: Response) => {
    try {
      const code = await this.tenantService.regenerateJoinCode(req.tenantId as string);
      res.json({ success: true, data: { code } });
    } catch (error) {
      logger.error('Error regenerando código del club', { error: (error as Error).message });
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };

  updateDirectoryListing = async (req: Request, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ success: false, message: 'Tenant ID requerido' });
        return;
      }
      const body = DirectoryListingBodySchema.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ success: false, message: 'Datos inválidos', errors: body.error.issues });
        return;
      }
      const listedInDirectory = await this.tenantService.setListedInDirectory(
        tenantId,
        body.data.listedInDirectory,
      );
      if (listedInDirectory === null) {
        res.status(404).json({ success: false, message: 'Club no encontrado' });
        return;
      }
      res.json({ success: true, data: { listedInDirectory } });
    } catch (error) {
      logger.error('Error actualizando visibilidad en directorio', { error: (error as Error).message });
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };
}
