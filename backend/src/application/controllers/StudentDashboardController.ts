import { Request, Response } from 'express';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { ServiceRequestModel } from '../../infrastructure/database/models/ServiceRequestModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { SystemConfigModel } from '../../infrastructure/database/models/SystemConfigModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { UserPreferencesModel } from '../../infrastructure/database/models/UserPreferencesModel';
import { TenantService } from '../services/TenantService';
import { TenantMembershipLimitError } from '../services/TenantMembershipLimitError';
import { JoinTenantParamsSchema } from '../dtos/joinRequest';
import { BookingService } from '../services/BookingService';
import { BalanceService } from '../services/BalanceService';
import { MoneyReportService } from '../services/MoneyReportService';
import { BalanceMovementsQuerySchema } from '../dtos/balance';
import { ScheduleValidationService } from '../services/ScheduleValidationService';
import { CancelBookingUseCase, CancellationRequest } from '../use-cases/CancelBookingUseCase';
import { createCancelBookingUseCase } from '../../infrastructure/di/cancelBookingFactory';
import { BookingIdParamsSchema } from '../dtos/cancellation';
import { toSafeTenantConfig } from '../mappers/tenantResponse';
import { sendCancellationError, sendValidationError } from './cancellationHttp';
import { Logger } from '../../infrastructure/services/Logger';
import { Types } from 'mongoose';
import { CourtBlockModel } from '../../infrastructure/database/models/CourtBlockModel';
import { clubNow } from '../../domain/services/ClubTime';
import { BookingConflictError } from '../../domain/errors/BookingErrors';
import { TenantOnboardingIncompleteError } from '../../domain/errors/TenantOnboardingErrors';
import { BookingPriceService } from '../services/BookingPriceService';
import { buildTenantSuspendedResponse, TenantSuspendedError } from '../dtos/tenantSuspension';

// Default base pricing
const DEFAULT_BASE_PRICING = {
  individualClass: 50000,
  groupClass: 35000,
  courtRental: 25000,
};

/**
 * Interface that extends the Express Request to include properties
 * added by authentication and tenant middlewares.
 * Compatibility with src/types/express/index.d.ts
 */
interface AuthenticatedRequest extends Request {
  user?: {
    id: string;
    role: any;
    uid?: string;
    email?: string;
    [key: string]: any;
  };
  tenantId?: string;
  requestId?: string;
}

const NOT_A_MEMBER = 'No perteneces a este club';

export class StudentDashboardController {
  private tenantService: TenantService;
  private bookingService: BookingService;
  private balanceService: BalanceService;
  private moneyReportService: MoneyReportService;
  private cancelBookingUseCase: CancelBookingUseCase;
  private cancellationLogger = new Logger({ controller: 'StudentDashboardController' });

  constructor(cancelBookingUseCase: CancelBookingUseCase = createCancelBookingUseCase()) {
    this.tenantService = new TenantService();
    this.bookingService = new BookingService();
    this.balanceService = new BalanceService();
    this.moneyReportService = new MoneyReportService(this.balanceService);
    this.cancelBookingUseCase = cancelBookingUseCase;
  }

  /**
   * GET /api/student-dashboard/bookings/:id/cancellation-preview
   * Muestra al estudiante qué pasará con su dinero antes de confirmar.
   */
  public getCancellationPreview = async (req: AuthenticatedRequest, res: Response) => {
    try {
      const request = await this.buildStudentCancellationRequest(req, res);
      if (!request) return;

      const preview = await this.cancelBookingUseCase.preview(request);
      return res.json({ success: true, data: preview });
    } catch (error) {
      return sendCancellationError(res, error, this.cancellationLogger);
    }
  };

  /**
   * POST /api/student-dashboard/bookings/:id/cancel
   */
  public cancelBooking = async (req: AuthenticatedRequest, res: Response) => {
    try {
      const request = await this.buildStudentCancellationRequest(req, res);
      if (!request) return;

      const result = await this.cancelBookingUseCase.execute(request);
      const message =
        result.refundedAmount > 0
          ? 'Reserva cancelada. El monto pagado fue devuelto a tu saldo del club'
          : 'Reserva cancelada';
      return res.json({ success: true, data: result, message });
    } catch (error) {
      return sendCancellationError(res, error, this.cancellationLogger);
    }
  };

  private async buildStudentCancellationRequest(
    req: AuthenticatedRequest,
    res: Response,
  ): Promise<CancellationRequest | null> {
    const params = BookingIdParamsSchema.safeParse(req.params);
    if (!params.success) {
      sendValidationError(res, params.error);
      return null;
    }
    if (!req.tenantId) {
      res.status(400).json({ success: false, message: 'X-Tenant-ID es requerido' });
      return null;
    }
    const firebaseUid = req.user?.uid;
    if (!firebaseUid) {
      res.status(401).json({ success: false, message: 'Usuario no autenticado' });
      return null;
    }
    const authUser = await AuthUserModel.findOne({ firebaseUid });
    const student = authUser ? await StudentModel.findOne({ authUserId: authUser._id }) : null;
    if (!student) {
      res.status(404).json({ success: false, message: 'Perfil de estudiante no encontrado' });
      return null;
    }

    return {
      bookingId: params.data.id,
      tenantId: req.tenantId,
      actor: { type: 'student', studentId: student._id.toString() },
    };
  }

  /**
   * Get student's recent activities (bookings, payments, service requests)
   */
  public getRecentActivities = async (req: AuthenticatedRequest, res: Response) => {

    try {
      const firebaseUid = req.user?.uid;
      if (!firebaseUid) {
        return res.status(401).json({ error: 'Usuario no autenticado' });
      }

      // Get AuthUser by Firebase UID
      const authUser = await AuthUserModel.findOne({ firebaseUid });
      if (!authUser) {
        return res.status(404).json({ error: 'Usuario no encontrado' });
      }

      // Get Student profile
      const student = await StudentModel.findOne({ authUserId: authUser._id });
      if (!student) {
        return res.status(404).json({ error: 'Perfil de estudiante no encontrado' });
      }


      // Parse filters from query params
      const fromDate = req.query.fromDate ? new Date(req.query.fromDate as string) : null;
      const toDate = req.query.toDate ? new Date(req.query.toDate as string) : null;
      const activityType = req.query.type as string | undefined;
      const limit = req.query.limit ? parseInt(req.query.limit as string, 10) : 50;

      // Default to last 30 days if no date filters provided
      const defaultFromDate = new Date();
      defaultFromDate.setDate(defaultFromDate.getDate() - 30);
      const startDate = fromDate || defaultFromDate;

      // Build date filter
      const dateFilter: any = {};
      if (startDate) {
        dateFilter.$gte = startDate;
      }
      if (toDate) {
        dateFilter.$lte = toDate;
      }

      // Fetch bookings with schedule and professor info
      const bookingQuery: any = {
        studentId: student._id,
      };
      if (Object.keys(dateFilter).length > 0) {
        bookingQuery.createdAt = dateFilter;
      }

      const bookings = await BookingModel.find(bookingQuery)
        .populate({
          path: 'scheduleId',
          populate: {
            path: 'professorId',
            select: 'name'
          }
        })
        .sort({ createdAt: -1 })
        .limit(limit);

      // Fetch payments with professor info
      const paymentQuery: any = {
        studentId: student._id,
      };
      if (Object.keys(dateFilter).length > 0) {
        paymentQuery.date = dateFilter;
      }

      const payments = await PaymentModel.find(paymentQuery)
        .populate('professorId', 'name')
        .sort({ date: -1 })
        .limit(limit);

      // Fetch service requests
      const serviceRequestQuery: any = {
        studentId: student._id,
      };
      if (Object.keys(dateFilter).length > 0) {
        serviceRequestQuery.createdAt = dateFilter;
      }

      const serviceRequests = await ServiceRequestModel.find(serviceRequestQuery)
        .sort({ createdAt: -1 })
        .limit(limit);

      // Transform data into unified activity format
      const activities: any[] = [];

      // Add bookings as activities
      for (const booking of bookings) {
        const schedule = booking.scheduleId as any;
        const professor = schedule?.professorId as any;

        activities.push({
          id: booking._id.toString(),
          type: 'booking',
          title: booking.status === 'confirmed' ? 'Clase reservada' :
            booking.status === 'cancelled' ? 'Reserva cancelada' : 'Reserva pendiente',
          description: professor?.name ? `Prof. ${professor.name}` : 'Profesor',
          date: booking.createdAt || new Date(),
          status: booking.status,
          icon: 'calendar_today',
          color: booking.status === 'confirmed' ? 'blue' :
            booking.status === 'cancelled' ? 'red' : 'orange'
        });
      }

      // Add payments as activities
      for (const payment of payments) {
        const professor = payment.professorId as any;

        activities.push({
          id: payment._id.toString(),
          type: 'payment',
          title: 'Pago realizado',
          description: `${professor?.name || 'Profesor'} - $${payment.amount.toLocaleString()}`,
          date: payment.date,
          status: 'completed',
          icon: 'payment',
          color: 'green'
        });
      }

      // Add service requests as activities
      for (const request of serviceRequests) {
        activities.push({
          id: request._id.toString(),
          type: 'service_request',
          title: 'Solicitud de servicio',
          description: request.notes || 'Servicio solicitado',
          date: request.createdAt,
          status: request.status,
          icon: 'support_agent',
          color: 'orange'
        });
      }

      // Filter by type if specified
      let filteredActivities = activities;
      if (activityType && activityType !== 'all') {
        filteredActivities = activities.filter(a => a.type === activityType);
      }

      // Sort all activities by date (most recent first)
      filteredActivities.sort((a, b) => {
        const dateA = new Date(a.date);
        const dateB = new Date(b.date);
        return dateB.getTime() - dateA.getTime();
      });


      res.json({
        items: filteredActivities
      });
    } catch (error) {
      console.error('Error getting recent activities:', error);
      console.error('Error stack:', error instanceof Error ? error.stack : 'No stack');
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get student info/profile
   */
  public getStudentInfo = async (req: AuthenticatedRequest, res: Response) => {

    try {
      const firebaseUid = req.user?.uid;
      if (!firebaseUid) {
        return res.status(401).json({ error: 'Usuario no autenticado' });
      }

      const authUser = await AuthUserModel.findOne({ firebaseUid });
      if (!authUser) {
        return res.status(404).json({ error: 'Usuario no encontrado' });
      }

      const student = await StudentModel.findOne({ authUserId: authUser._id });
      if (!student) {
        return res.status(404).json({ error: 'Perfil de estudiante no encontrado' });
      }

      const activeId = student.activeTenantId?.toString();
      const tenantId =
        req.tenantId ||
        (activeId && (await this.tenantService.isStudentMember(student._id.toString(), activeId))
          ? activeId
          : undefined);

      if (tenantId) {
        if (!Types.ObjectId.isValid(tenantId)) {
          return res.status(400).json({ error: 'tenantId inválido' });
        }

        const tenantObjectId = new Types.ObjectId(tenantId);

        // Get statistics
        const totalBookings = await BookingModel.countDocuments({
          studentId: student._id,
          tenantId: tenantObjectId,
        });

        const totalPayments = await PaymentModel.countDocuments({
          studentId: student._id,
          tenantId: tenantObjectId,
        });

        const totalSpent = await this.moneyReportService.getStudentSpent({
          studentId: student._id,
          tenantId: tenantObjectId,
        });

        const totalBookingsSum = await BookingModel.aggregate([
          {
            $match: {
              studentId: student._id,
              status: 'confirmed',
              tenantId: tenantObjectId,
            },
          },
          { $group: { _id: null, total: { $sum: '$price' } } },
        ]);

        // Calculate balance from source of truth (Payments and Bookings)
        // This ensures accuracy and consistency
        const currentBalance = await this.balanceService.getBalance(
          student._id,
          tenantObjectId,
          true // Sync cache when different
        );

        res.json({
          id: student._id,
          name: student.name,
          email: student.email,
          phone: student.phone,
          level: 'Principiante',
          totalClasses: totalBookings,
          totalPayments: totalPayments,
          totalSpent,
          totalPaid: totalSpent,
          balance: currentBalance,  // Calculated from source of truth
          availableBalance: currentBalance > 0 ? currentBalance : 0,
          currentDebt: currentBalance < 0 ? Math.abs(currentBalance) : 0,
          totalReservationsValue: totalBookingsSum[0]?.total || 0,
        });
        return;
      }

      // Recalculate balance for synchronization (global)
      const totalPaymentsSum = await PaymentModel.aggregate([
        { $match: { studentId: student._id, status: 'paid' } },
        { $group: { _id: null, total: { $sum: '$amount' } } },
      ]);

      const totalBookingsSum = await BookingModel.aggregate([
        { $match: { studentId: student._id, status: 'confirmed' } },
        { $group: { _id: null, total: { $sum: '$price' } } },
      ]);

      const recalculatedBalance =
        (totalPaymentsSum[0]?.total || 0) -
        (totalBookingsSum[0]?.total || 0);

      // Update balance in DB if it's different (or just to be safe)
      if (student.balance !== recalculatedBalance) {
        student.balance = recalculatedBalance;
        await student.save();
      }

      // Get statistics
      const totalBookings = await BookingModel.countDocuments({ studentId: student._id });
      const totalPayments = await PaymentModel.countDocuments({ studentId: student._id });
      const totalSpent = await this.moneyReportService.getStudentSpent({ studentId: student._id });

      res.json({
        id: student._id,
        name: student.name,
        email: student.email,
        phone: student.phone,
        level: 'Principiante', // Default level, can be extended in future
        totalClasses: totalBookings,
        totalPayments: totalPayments,
        totalSpent,
        totalPaid: totalSpent,
        balance: recalculatedBalance,
        availableBalance: recalculatedBalance > 0 ? recalculatedBalance : 0,
        currentDebt: recalculatedBalance < 0 ? Math.abs(recalculatedBalance) : 0,
        totalReservationsValue: totalBookingsSum[0]?.total || 0,
      });
    } catch (error) {
      console.error('Error getting student info:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get list of professors for the active tenant
   * TEN-96: Updated to filter by tenant (multi-tenancy)
   */
  public getProfessors = async (req: AuthenticatedRequest, res: Response) => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        return res.status(400).json({
          error: 'Tenant ID requerido. Selecciona un centro primero.'
        });
      }

      // Get base pricing
      const baseConfig = await SystemConfigModel.findOne({ key: 'base_pricing' });
      const basePricing = baseConfig?.value || DEFAULT_BASE_PRICING;

      // Get active professors for this tenant
      const professorTenants = await ProfessorTenantModel.find({
        tenantId: new Types.ObjectId(tenantId),
        isActive: true,
      })
        .populate('professorId', 'name email phone specialties hourlyRate pricing experienceYears rating')
        .lean();

      const professorsData = professorTenants.map((pt: any) => {
        const prof = pt.professorId;
        if (!prof) return null;

        const effectivePricing = BookingPriceService.resolveEffectivePricing(
          basePricing,
          prof.pricing,
          pt.pricing
        );

        return {
          id: prof._id.toString(),
          name: prof.name,
          email: prof.email,
          phone: prof.phone || '',
          specialties: prof.specialties || [],
          hourlyRate: prof.hourlyRate || 0,
          pricing: effectivePricing,
          experienceYears: prof.experienceYears || 0,
          rating: prof.rating || 0,
        };
      }).filter((p: any) => p !== null);

      res.json({ items: professorsData });
    } catch (error) {
      console.error('Error getting professors:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get available schedules for a specific professor
   * TEN-90: Actualizado para mantener compatibilidad
   */
  public getAvailableSchedules = async (req: AuthenticatedRequest, res: Response) => {

    try {
      const { professorId } = req.query;

      if (!professorId) {
        return res.status(400).json({ error: 'professorId es requerido' });
      }

      const query: any = {
        professorId,
        startTime: { $gte: clubNow() }, // Only future schedules
        isAvailable: true, // Only available slots
        $or: [
          { isBlocked: { $exists: false } },
          { isBlocked: false }
        ]
      };

      // Strict tenant filtering: If a tenant is selected, ONLY show schedules for that tenant
      query.tenantId = req.tenantId
        ? new Types.ObjectId(req.tenantId)
        : { $in: await this.findMemberTenantIds(req) };

      // Get all schedules for the professor that don't have a booking yet
      const schedules = await ScheduleModel.find(query)
        .populate('tenantId', 'name slug config')
        .populate('courtId', 'name')
        .sort({ startTime: 1 })
        .limit(100);

      // Filter schedules that have conflicts with court_rental bookings
      const scheduleValidationService = new ScheduleValidationService();
      const tenantIdForValidation = req.tenantId 
        ? new Types.ObjectId(req.tenantId) 
        : schedules.length > 0 && schedules[0].tenantId 
          ? new Types.ObjectId((schedules[0].tenantId as any)._id.toString())
          : null;

      let validSchedules: typeof schedules = schedules;
      if (tenantIdForValidation) {
        validSchedules = await scheduleValidationService.filterSchedulesWithoutConflicts(
          schedules as any,
          tenantIdForValidation
        ) as typeof schedules;
      }

      const schedulesData: any[] = [];

      for (const schedule of validSchedules) {
        const tenantId = schedule.tenantId ? (schedule.tenantId as any)._id.toString() : null;

        // SECURITY CHECK: Verify if professor is active in this tenant
        if (tenantId) {
          const isActive = await ProfessorTenantModel.exists({
            professorId: new Types.ObjectId(professorId as string),
            tenantId: new Types.ObjectId(tenantId),
            isActive: true
          });

          if (!isActive) continue;
        }

        schedulesData.push({
          id: schedule._id.toString(),
          professorId: schedule.professorId.toString(),
          tenantId: schedule.tenantId ? (schedule.tenantId as any)._id.toString() : null,
          tenantName: schedule.tenantId ? (schedule.tenantId as any).name : null,
          courtId: schedule.courtId ? (schedule.courtId as any)._id.toString() : null,
          courtName: schedule.courtId ? (schedule.courtId as any).name : null,
          startTime: schedule.startTime,
          endTime: schedule.endTime,
          type: 'individual_class', // Default type since we removed it from schedule
          price: 0, // Price is now set during booking
          status: schedule.status
        });
      }

      res.json({ items: schedulesData });
    } catch (error) {
      console.error('Error getting available schedules:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get professor schedules grouped by tenant (center)
   * TEN-90: MT-BACK-008
   * GET /api/student-dashboard/professors/:professorId/schedules
   */
  getProfessorSchedules = async (req: Request, res: Response) => {

    try {
      const { professorId } = req.params;

      if (!professorId) {
        return res.status(400).json({ error: 'professorId es requerido' });
      }

      // Verify professor exists
      const professor = await ProfessorModel.findById(professorId);
      if (!professor) {
        return res.status(404).json({ error: 'Profesor no encontrado' });
      }

      // Get all available schedules for the professor
      const query: any = {
        professorId: new Types.ObjectId(professorId),
        startTime: { $gte: clubNow() }, // Only future schedules
        isAvailable: true, // Only available slots
        $or: [
          { isBlocked: { $exists: false } },
          { isBlocked: false }
        ]
      };

      // Cast to AuthenticatedRequest to access tenantId
      const authReq = req as AuthenticatedRequest;
      if (authReq.tenantId) {
        query.tenantId = new Types.ObjectId(authReq.tenantId);
      }

      const schedules = await ScheduleModel.find(query)
        .populate('tenantId', 'name slug config')
        .populate('courtId', 'name')
        .sort({ startTime: 1 })
        .limit(200);

      // Filter schedules that have conflicts with court_rental bookings
      const scheduleValidationService = new ScheduleValidationService();
      const tenantIdForValidation = authReq.tenantId 
        ? new Types.ObjectId(authReq.tenantId) 
        : schedules.length > 0 && schedules[0].tenantId 
          ? new Types.ObjectId((schedules[0].tenantId as any)._id.toString())
          : null;

      let validSchedules: typeof schedules = schedules;
      if (tenantIdForValidation) {
        validSchedules = await scheduleValidationService.filterSchedulesWithoutConflicts(
          schedules as any,
          tenantIdForValidation
        ) as typeof schedules;
      }

      // Group schedules by tenantId
      const groupedByTenant: Record<string, any> = {};

      for (const schedule of validSchedules) {
        const tenantId = schedule.tenantId ? (schedule.tenantId as any)._id.toString() : 'unknown';
        const tenant = schedule.tenantId as any;

        if (!groupedByTenant[tenantId]) {
          groupedByTenant[tenantId] = {
            tenantId,
            tenantName: tenant?.name || 'Centro desconocido',
            tenantSlug: tenant?.slug || '',
            tenantLogo: tenant?.config?.logo || null,
            schedules: [],
          };
        }

        groupedByTenant[tenantId].schedules.push({
          id: schedule._id.toString(),
          date: schedule.date,
          startTime: schedule.startTime,
          endTime: schedule.endTime,
          status: schedule.status || 'pending',
          notes: schedule.notes,
          isAvailable: schedule.isAvailable,
          isBlocked: schedule.isBlocked,
          courtId: schedule.courtId ? (schedule.courtId as any)._id.toString() : null,
          courtName: schedule.courtId ? (schedule.courtId as any).name : null,
        });
      }

      const result = {
        professorId: professor._id.toString(),
        professorName: professor.name,
        schedules: Object.values(groupedByTenant),
      };

      res.json(result);
    } catch (error) {
      console.error('Error getting professor schedules:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get schedules for a specific tenant, grouped by professor
   * TEN-90: MT-BACK-008
   * GET /api/student-dashboard/tenants/:tenantId/schedules
   */
  getTenantSchedules = async (req: Request, res: Response) => {

    try {
      const { tenantId } = req.params;

      if (!tenantId) {
        return res.status(400).json({ error: 'tenantId es requerido' });
      }

      // Verify tenant exists
      const tenant = await TenantModel.findById(tenantId);
      if (!tenant) {
        return res.status(404).json({ error: 'Centro no encontrado' });
      }

      if (!tenant.isActive) {
        return res.status(400).json({ error: 'El centro no está activo' });
      }

      // Get active professors for this tenant first
      const activeProfessorTenants = await ProfessorTenantModel.find({
        tenantId: new Types.ObjectId(tenantId),
        isActive: true
      }).select('professorId');

      const activeProfessorIds = activeProfessorTenants.map(pt => pt.professorId);

      // Get all available schedules for this tenant, filtering by active professors
      const schedules = await ScheduleModel.find({
        tenantId: new Types.ObjectId(tenantId),
        professorId: { $in: activeProfessorIds }, // Only show active professors
        startTime: { $gte: clubNow() }, // Only future schedules
        isAvailable: true, // Only available slots
        $or: [
          { isBlocked: { $exists: false } },
          { isBlocked: false }
        ]
      })
        .populate('professorId', 'name email specialties pricing hourlyRate')
        .sort({ startTime: 1 })
        .limit(200);

      // Filter schedules that have conflicts with court_rental bookings
      const scheduleValidationService = new ScheduleValidationService();
      const validSchedules = await scheduleValidationService.filterSchedulesWithoutConflicts(
        schedules as any,
        new Types.ObjectId(tenantId)
      ) as typeof schedules;

      // Group schedules by professorId
      const groupedByProfessor: Record<string, any> = {};

      for (const schedule of validSchedules) {
        const professorId = schedule.professorId ? schedule.professorId.toString() : 'unknown';
        const professor = schedule.professorId as any;

        if (!groupedByProfessor[professorId]) {
          groupedByProfessor[professorId] = {
            professorId,
            professorName: professor?.name || 'Profesor desconocido',
            professorEmail: professor?.email || '',
            specialties: professor?.specialties || [],
            schedules: [],
          };
        }

        groupedByProfessor[professorId].schedules.push({
          id: schedule._id.toString(),
          date: schedule.date,
          startTime: schedule.startTime,
          endTime: schedule.endTime,
          status: schedule.status || 'pending',
          notes: schedule.notes,
        });
      }

      const result = {
        tenantId: tenant._id.toString(),
        tenantName: tenant.name,
        tenantSlug: tenant.slug,
        tenantLogo: tenant.config?.logo || null,
        schedules: Object.values(groupedByProfessor),
      };

      res.json(result);
    } catch (error) {
      console.error('Error getting tenant schedules:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get all available schedules grouped by tenant and professor
   * TEN-90: MT-BACK-008
   * GET /api/student-dashboard/available-schedules
   */
  getAllAvailableSchedules = async (req: Request, res: Response) => {

    try {
      // Get all available schedules across all tenants
      // Get active professor-tenant relationships first
      const activeLinks = await ProfessorTenantModel.find({ isActive: true }).select('professorId tenantId');

      // Create a Set of valid "tenantId:professorId" strings for fast lookup
      const validLinks = new Set(activeLinks.map(link => `${link.tenantId.toString()}:${link.professorId.toString()}`));

      const memberTenantIds = await this.findMemberTenantIds(req);

      // Get all future schedules
      const schedules = await ScheduleModel.find({
        tenantId: { $in: memberTenantIds },
        startTime: { $gte: clubNow() }, // Only future schedules
        isAvailable: true, // Only available slots
        $or: [
          { isBlocked: { $exists: false } },
          { isBlocked: false }
        ]
      })
        .populate('tenantId', 'name slug config')
        .populate('professorId', 'name email specialties')
        .sort({ startTime: 1 })
        .limit(500);

      // Filter schedules by tenant groups to validate against court_rental bookings
      // Group schedules by tenantId first for batch validation
      const schedulesByTenant: Record<string, typeof schedules> = {};
      for (const schedule of schedules) {
        const tenantId = schedule.tenantId ? (schedule.tenantId as any)._id.toString() : 'unknown';
        if (!schedulesByTenant[tenantId]) {
          schedulesByTenant[tenantId] = [];
        }
        schedulesByTenant[tenantId].push(schedule);
      }

      // Validate schedules per tenant and collect valid ones
      const scheduleValidationService = new ScheduleValidationService();
      const validSchedules: typeof schedules = [];
      
      for (const [tenantIdStr, tenantSchedules] of Object.entries(schedulesByTenant)) {
        if (tenantIdStr === 'unknown') {
          // Schedules without tenant cannot have conflicts
          validSchedules.push(...tenantSchedules);
          continue;
        }
        
        const tenantIdObj = new Types.ObjectId(tenantIdStr);
        const filtered = await scheduleValidationService.filterSchedulesWithoutConflicts(
          tenantSchedules as any,
          tenantIdObj
        ) as typeof schedules;
        validSchedules.push(...filtered);
      }

      // Group by tenant first, then by professor AND filter invalid links
      const groupedByTenant: Record<string, any> = {};

      for (const schedule of validSchedules) {
        const tenantId = schedule.tenantId ? (schedule.tenantId as any)._id.toString() : 'unknown';
        const professorId = schedule.professorId ? (schedule.professorId as any)._id.toString() : 'unknown';

        // SECURITY CHECK: Skip if this specific professor-tenant combination is not active
        if (!validLinks.has(`${tenantId}:${professorId}`)) {
          continue;
        }

        const tenant = schedule.tenantId as any;

        const professor = schedule.professorId as any;

        if (!groupedByTenant[tenantId]) {
          groupedByTenant[tenantId] = {
            tenantId,
            tenantName: tenant?.name || 'Centro desconocido',
            tenantSlug: tenant?.slug || '',
            tenantLogo: tenant?.config?.logo || null,
            professors: {},
          };
        }

        if (!groupedByTenant[tenantId].professors[professorId]) {
          groupedByTenant[tenantId].professors[professorId] = {
            professorId,
            professorName: professor?.name || 'Profesor desconocido',
            professorEmail: professor?.email || '',
            specialties: professor?.specialties || [],
            schedules: [],
          };
        }

        groupedByTenant[tenantId].professors[professorId].schedules.push({
          id: schedule._id.toString(),
          date: schedule.date,
          startTime: schedule.startTime,
          endTime: schedule.endTime,
          status: schedule.status || 'pending',
          notes: schedule.notes,
        });
      }

      // Transform professors object to array
      const result = Object.values(groupedByTenant).map((tenantGroup: any) => ({
        tenantId: tenantGroup.tenantId,
        tenantName: tenantGroup.tenantName,
        tenantSlug: tenantGroup.tenantSlug,
        tenantLogo: tenantGroup.tenantLogo,
        professors: Object.values(tenantGroup.professors),
      }));

      res.json({ items: result });
    } catch (error) {
      console.error('Error getting all available schedules:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Book a lesson
   */
  public bookLesson = async (req: AuthenticatedRequest, res: Response) => {

    try {
      const firebaseUid = req.user?.uid;
      if (!firebaseUid) {
        return res.status(401).json({ error: 'Usuario no autenticado' });
      }

      const { scheduleId, serviceType } = req.body;


      if (!scheduleId) {
        return res.status(400).json({ error: 'scheduleId es requerido' });
      }

      if (!serviceType) {
        return res.status(400).json({ error: 'serviceType es requerido' });
      }

      // Get student
      const authUser = await AuthUserModel.findOne({ firebaseUid });
      if (!authUser) {
        return res.status(404).json({ error: 'Usuario no encontrado' });
      }

      const student = await StudentModel.findOne({ authUserId: authUser._id });
      if (!student) {
        return res.status(404).json({ error: 'Perfil de estudiante no encontrado' });
      }


      // Check if schedule exists and is available
      const schedule = await ScheduleModel.findById(scheduleId);
      if (!schedule) {
        return res.status(404).json({ error: 'Horario no encontrado' });
      }

      if (!schedule.isAvailable) {
        return res.status(409).json({ success: false, message: 'Este horario ya no está disponible' });
      }

      // Get professor from schedule
      const professor = await ProfessorModel.findById(schedule.professorId);
      if (!professor) {
        return res.status(404).json({ error: 'Profesor no encontrado' });
      }

      // Get tenantId from schedule (required for multi-tenancy)
      const tenantId = schedule.tenantId;
      if (!(await this.tenantService.isStudentMember(student._id.toString(), tenantId.toString()))) {
        return res.status(403).json({ success: false, message: NOT_A_MEMBER });
      }

      const baseConfig = await SystemConfigModel.findOne({ key: 'base_pricing' });
      const professorTenant = await ProfessorTenantModel.findOne({
        professorId: schedule.professorId,
        tenantId,
      });
      const lessonPrice = BookingPriceService.resolveLessonPrice(
        String(serviceType),
        professor.pricing,
        baseConfig?.value || DEFAULT_BASE_PRICING,
        professorTenant?.pricing
      );
      if (lessonPrice === null) {
        return res.status(400).json({ error: 'serviceType no válido para una clase' });
      }

      // Create booking using service
      const booking = await this.bookingService.createBooking({
        tenantId: tenantId.toString(),
        scheduleId: scheduleId.toString(),
        studentId: student._id.toString(),
        serviceType: serviceType as any,
        price: lessonPrice
      });

      res.status(201).json({
        id: booking._id,
        studentId: booking.studentId,
        scheduleId: booking.scheduleId,
        courtId: booking.courtId?.toString(),
        serviceType: booking.serviceType,
        status: booking.status,
        price: booking.price,
        createdAt: booking.createdAt
      });
    } catch (error) {
      if (error instanceof TenantSuspendedError) {
        return res.status(403).json(buildTenantSuspendedResponse());
      }
      if (error instanceof BookingConflictError) {
        return res.status(409).json({ success: false, message: error.message });
      }
      if (error instanceof TenantOnboardingIncompleteError) {
        return res.status(403).json({
          success: false,
          message: error.message,
          code: 'TENANT_ONBOARDING_INCOMPLETE',
          missingSteps: error.missingSteps
        });
      }
      console.error('Error booking lesson:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get student bookings
   */
  public getBookings = async (req: AuthenticatedRequest, res: Response) => {

    try {
      const firebaseUid = req.user?.uid;
      if (!firebaseUid) {
        return res.status(401).json({ error: 'Usuario no autenticado' });
      }

      // Get AuthUser by Firebase UID
      const authUser = await AuthUserModel.findOne({ firebaseUid });
      if (!authUser) {
        return res.status(404).json({ error: 'Usuario no encontrado' });
      }

      // Get Student profile
      const student = await StudentModel.findOne({ authUserId: authUser._id });
      if (!student) {
        return res.status(404).json({ error: 'Perfil de estudiante no encontrado' });
      }


      // Get base pricing for professor pricing calculation
      const baseConfig = await SystemConfigModel.findOne({ key: 'base_pricing' });
      const basePricing = baseConfig?.value || DEFAULT_BASE_PRICING;

      // Build query with tenantId filter if present
      const bookingQuery: any = {
        studentId: student._id,
      };

      // Filter by tenantId if provided (from middleware)
      if (req.tenantId) {
        bookingQuery.tenantId = new Types.ObjectId(req.tenantId);
      }

      // Filter by serviceType if provided
      if (req.query.serviceType) {
        bookingQuery.serviceType = req.query.serviceType;
      }

      // Parse date filters from query params
      const fromDate = req.query.fromDate ? new Date(req.query.fromDate as string) : null;
      const toDate = req.query.toDate ? new Date(req.query.toDate as string) : null;

      // Fetch all bookings for the student with populated schedule, professor, and court
      // Only populate scheduleId if it exists (not for court_rental)
      let bookings = await BookingModel.find(bookingQuery)
        .populate({
          path: 'scheduleId',
          populate: {
            path: 'professorId',
            select: 'name email specialties pricing hourlyRate'
          },
          strictPopulate: false // Allow null scheduleId
        })
        .populate({
          path: 'professorId',
          select: 'name email specialties pricing hourlyRate',
          strictPopulate: false // Allow null professorId
        })
        .populate({
          path: 'courtId',
          select: 'name type price',
          strictPopulate: false // Allow null courtId
        })
        .sort({ createdAt: -1 });

      // Filter by date if provided (after populate to access schedule.startTime)
      if (fromDate || toDate) {
        bookings = bookings.filter((booking) => {
          const schedule = booking.scheduleId as any;
          let bookingDateTime: Date;

          if (booking.serviceType === 'court_rental') {
            bookingDateTime = booking.bookingDate || booking.createdAt || new Date();
          } else if (schedule?.startTime) {
            bookingDateTime = new Date(schedule.startTime);
          } else {
            bookingDateTime = booking.bookingDate || booking.createdAt || new Date();
          }

          if (fromDate && bookingDateTime < fromDate) {
            return false;
          }
          if (toDate && bookingDateTime > toDate) {
            return false;
          }
          return true;
        });
      }


      // Format bookings according to frontend BookingModel structure
      const bookingsData = bookings.map((booking) => {
        const schedule = booking.scheduleId as any;
        const professor = (schedule?.professorId || booking.professorId) as any;
        const court = booking.courtId as any;

        // Calculate effective pricing for the professor
        const effectivePricing = {
          individualClass:
            professor?.pricing?.individualClass ?? basePricing.individualClass,
          groupClass: professor?.pricing?.groupClass ?? basePricing.groupClass,
          courtRental: professor?.pricing?.courtRental ?? basePricing.courtRental,
        };

        // For court_rental, use bookingDate if available, otherwise use current date
        let startTime = '';
        let endTime = '';

        if (booking.serviceType === 'court_rental') {
          // For court rentals, use bookingDate or createdAt as the time reference
          const bookingDateTime = booking.bookingDate || booking.createdAt || new Date();
          const startDateTime = new Date(bookingDateTime);
          startTime = startDateTime.toISOString();
          // Default to 1 hour duration for court rentals (using UTC)
          const endDateTime = new Date(startDateTime);
          endDateTime.setUTCHours(endDateTime.getUTCHours() + 1);
          endTime = endDateTime.toISOString();
        } else if (schedule) {
          // For classes with schedule, use schedule times
          startTime = schedule.startTime ? new Date(schedule.startTime).toISOString() : '';
          endTime = schedule.endTime ? new Date(schedule.endTime).toISOString() : '';
        } else {
          // Fallback: use bookingDate or createdAt
          const bookingDateTime = booking.bookingDate || booking.createdAt || new Date();
          const startDateTime = new Date(bookingDateTime);
          startTime = startDateTime.toISOString();
          const endDateTime = new Date(startDateTime);
          endDateTime.setUTCHours(endDateTime.getUTCHours() + 1);
          endTime = endDateTime.toISOString();
        }

        return {
          id: booking._id.toString(),
          professor: {
            id: professor?._id?.toString() || '',
            name: professor?.name || '',
            email: professor?.email || '',
            specialties: professor?.specialties || [],
            pricing: effectivePricing,
          },
          schedule: {
            id: schedule?._id?.toString() || '',
            professorId: schedule?.professorId?._id?.toString() || schedule?.professorId?.toString() || professor?._id?.toString() || '',
            startTime: startTime,
            endTime: endTime,
            type: booking.serviceType === 'court_rental' ? 'court_rental' : (booking.serviceType === 'group_class' ? 'group_class' : 'individual_class'),
            price: booking.price,
            status: schedule?.status || booking.status || 'pending',
          },
          court: court ? {
            id: court._id?.toString() || '',
            name: court.name || '',
            type: court.type || 'tennis',
            price: court.price || 0,
          } : null,
          serviceType: booking.serviceType,
          price: booking.price,
          status: booking.status,
          createdAt: booking.createdAt ? new Date(booking.createdAt).toISOString() : new Date().toISOString(),
        };
      });


      res.json({ items: bookingsData });
    } catch (error) {
      console.error('Error getting bookings:', error);
      console.error('Error stack:', error instanceof Error ? error.stack : 'No stack');
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Book a court (court rental)
   * TEN-89: MT-BACK-007
   */
  public bookCourt = async (req: AuthenticatedRequest, res: Response) => {

    try {
      const firebaseUid = req.user?.uid;
      if (!firebaseUid) {
        return res.status(401).json({ error: 'Usuario no autenticado' });
      }

      const { courtId, startTime, endTime, studentId } = req.body;

      if (!courtId) {
        return res.status(400).json({ error: 'courtId es requerido' });
      }

      if (!startTime || !endTime) {
        return res.status(400).json({ error: 'startTime y endTime son requeridos' });
      }

      let student;
      if (studentId && req.user?.role === 'tenant_admin') {
        student = await StudentModel.findById(studentId);
        if (!student) {
          return res.status(404).json({ error: 'Estudiante no encontrado' });
        }
      } else {
        const authUser = await AuthUserModel.findOne({ firebaseUid });
        if (!authUser) {
          return res.status(404).json({ error: 'Usuario no encontrado' });
        }
        student = await StudentModel.findOne({ authUserId: authUser._id });
        if (!student) {
          return res.status(404).json({ error: 'Perfil de estudiante no encontrado' });
        }
      }


      // Check if court exists and is available
      const court = await CourtModel.findById(courtId);
      if (!court) {
        return res.status(404).json({ error: 'Cancha no encontrada' });
      }

      if (!court.isActive) {
        return res.status(400).json({ error: 'Esta cancha no está disponible' });
      }

      const tenantId = court.tenantId;
      if (!tenantId) {
        return res.status(400).json({ error: 'La cancha no tiene un tenant asociado' });
      }

      if (req.user?.role === 'tenant_admin' && (!req.tenantId || tenantId.toString() !== req.tenantId)) {
        return res.status(403).json({ error: 'No tienes acceso a crear reservas en este centro' });
      }

      if (!(await this.tenantService.isStudentMember(student._id.toString(), tenantId.toString()))) {
        return res.status(403).json({ success: false, message: NOT_A_MEMBER });
      }

      // Parse dates - they come as ISO strings in UTC
      const requestedStart = new Date(startTime);
      const requestedEnd = new Date(endTime);

      // Validate date range
      if (Number.isNaN(requestedStart.getTime()) || Number.isNaN(requestedEnd.getTime())) {
        return res.status(400).json({ error: 'startTime y endTime deben ser fechas válidas' });
      }

      if (requestedStart >= requestedEnd) {
        return res.status(400).json({ error: 'La hora de inicio debe ser anterior a la hora de fin' });
      }

      if (typeof court.price !== 'number' || court.price < 0) {
        return res.status(400).json({ error: 'La cancha no tiene un precio configurado' });
      }

      const courtPrice = BookingPriceService.calculateCourtPrice(court.price, requestedStart, requestedEnd);

      // Check for conflicting bookings for this specific court
      // We need to check both court_rental and lessons that have this court assigned
      const oneHourBefore = new Date(requestedStart);
      oneHourBefore.setUTCHours(oneHourBefore.getUTCHours() - 1);

      // Find all bookings for this specific court that might overlap
      // Use central BookingService to handle conflict checks, booking creation, and balance deduction
      const booking = await this.bookingService.createBooking({
        tenantId: tenantId.toString(),
        studentId: student._id.toString(),
        courtId: courtId.toString(),
        startTime: requestedStart,
        endTime: requestedEnd,
        serviceType: 'court_rental',
        price: courtPrice,
        bookedByAdmin: Boolean(studentId) && req.user?.role === 'tenant_admin'
      });

      res.status(201).json({
        id: booking._id,
        studentId: booking.studentId,
        courtId: booking.courtId?.toString(),
        serviceType: booking.serviceType,
        status: booking.status,
        price: booking.price,
        startTime: requestedStart.toISOString(),
        endTime: requestedEnd.toISOString(),
        createdAt: booking.createdAt
      });
    } catch (error) {
      if (error instanceof TenantSuspendedError) {
        return res.status(403).json(buildTenantSuspendedResponse());
      }
      if (error instanceof BookingConflictError) {
        return res.status(409).json({ success: false, message: error.message });
      }
      if (error instanceof TenantOnboardingIncompleteError) {
        return res.status(403).json({
          success: false,
          message: error.message,
          code: 'TENANT_ONBOARDING_INCOMPLETE',
          missingSteps: error.missingSteps
        });
      }
      console.error('Error booking court:', error);
      const errorMessage = error instanceof Error ? error.message : String(error);
      const errorStack = error instanceof Error ? error.stack : 'No stack trace';
      console.error('Error details:', { errorMessage, errorStack });
      
      // Check if it's a conflict error (court already booked)
      const isConflictError = errorMessage.includes('ocupado') || 
                             errorMessage.includes('no está disponible') ||
                             errorMessage.includes('conflict');
      
      // Return 409 Conflict for booking conflicts, 500 for other errors
      const isInsufficientBalance = errorMessage.includes('Saldo insuficiente');
      const statusCode = isInsufficientBalance ? 402 : isConflictError ? 409 : 500;
      const defaultMessage = isInsufficientBalance
        ? errorMessage
        : isConflictError
        ? 'El horario seleccionado para esta cancha ya está ocupado'
        : 'Error interno del servidor';
      
      res.status(statusCode).json({
        error: defaultMessage,
        message: errorMessage,
        details: process.env.NODE_ENV === 'development' ? errorStack : undefined
      });
    }
  };

  /**
   * Get tenants (centers) where the student has made bookings
   * TEN-91: MT-BACK-009
   * GET /api/student-dashboard/tenants
   */
  public getMyTenants = async (req: AuthenticatedRequest, res: Response) => {

    try {
      const firebaseUid = req.user?.uid;
      if (!firebaseUid) {
        return res.status(401).json({ error: 'Usuario no autenticado' });
      }

      // Get AuthUser by Firebase UID
      const authUser = await AuthUserModel.findOne({ firebaseUid });
      if (!authUser) {
        return res.status(404).json({ error: 'Usuario no encontrado' });
      }

      // Get Student profile
      const student = await StudentModel.findOne({ authUserId: authUser._id });
      if (!student) {
        return res.status(404).json({ error: 'Perfil de estudiante no encontrado' });
      }

      // Get all active StudentTenant relationships
      const studentTenants = await StudentTenantModel.find({
        studentId: student._id,
        isActive: true,
      })
        .populate('tenantId', 'name slug config isActive')
        .sort({ joinedAt: -1 });

      // Get last booking for each tenant
      const tenantsWithActivity = await Promise.all(
        studentTenants.map(async (st) => {
          const tenant = st.tenantId as any;

          // Get last booking for this student in this tenant
          const lastBooking = await BookingModel.findOne({
            studentId: student._id,
            tenantId: tenant._id,
          })
            .sort({ createdAt: -1 })
            .limit(1)
            .lean();

          // Calculate balance from source of truth (Payments and Bookings) per tenant
          const calculatedBalance = await this.balanceService.getBalance(
            student._id,
            tenant._id,
            false // Don't sync cache, just calculate
          );

          return {
            id: tenant._id.toString(),
            name: tenant.name,
            slug: tenant.slug,
            logo: tenant.config?.logo || null,
            config: toSafeTenantConfig(tenant.config),
            isActive: st.isActive,
            tenantActive: tenant.isActive,
            joinedAt: st.joinedAt,
            balance: calculatedBalance, // Calculated from source of truth
            lastBooking: lastBooking ? {
              id: lastBooking._id.toString(),
              createdAt: lastBooking.createdAt,
            } : null,
          };
        })
      );

      res.json({ items: tenantsWithActivity });
    } catch (error) {
      console.error('Error getting student tenants:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get all available active tenants (for selection)
   * TEN-91: MT-BACK-009
   * GET /api/student-dashboard/tenants/available
   */
  getAvailableTenants = async (req: Request, res: Response): Promise<void> => {
    try {
      const memberTenantIds = await this.findMemberTenantIds(req);
      const tenants = await TenantModel.find({ _id: { $in: memberTenantIds }, isActive: true })
        .select('_id name slug domain config isActive')
        .lean();

      const items = tenants.map((tenant) => ({
        id: tenant._id.toString(),
        name: tenant.name,
        slug: tenant.slug,
        domain: tenant.domain || null,
        logo: tenant.config?.logo || null,
        config: toSafeTenantConfig(tenant.config),
        isActive: tenant.isActive,
      }));

      res.json({ items });
    } catch (error) {
      console.error('Error getting available tenants:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get available time slots for a court on a specific date
   * GET /api/student-dashboard/courts/:courtId/available-slots?date=YYYY-MM-DD
   */
  getCourtAvailableSlots = async (req: AuthenticatedRequest, res: Response): Promise<void> => {
    try {
      const { courtId } = req.params;
      const { date } = req.query;
      const tenantId = req.tenantId;

      if (!courtId) {
        res.status(400).json({ error: 'courtId es requerido' });
        return;
      }

      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido. Selecciona un centro primero.' });
        return;
      }

      // Parse date or use today
      // Important: Use UTC to avoid timezone issues
      let targetDate: Date;
      if (date) {
        // Parse date string (YYYY-MM-DD) and create UTC date
        const dateParts = (date as string).split('-');
        targetDate = new Date(Date.UTC(
          parseInt(dateParts[0]),
          parseInt(dateParts[1]) - 1, // Month is 0-indexed
          parseInt(dateParts[2]),
          0, 0, 0, 0
        ));
      } else {
        const now = clubNow();
        targetDate = new Date(Date.UTC(
          now.getUTCFullYear(),
          now.getUTCMonth(),
          now.getUTCDate(),
          0, 0, 0, 0
        ));
      }

      const nextDay = new Date(targetDate);
      nextDay.setUTCDate(nextDay.getUTCDate() + 1);

      // Verify court exists and belongs to tenant
      const court = await CourtModel.findOne({
        _id: new Types.ObjectId(courtId),
        tenantId: new Types.ObjectId(tenantId),
        isActive: true,
      }).populate('tenantId');

      if (!court) {
        res.status(404).json({ error: 'Cancha no encontrada o no disponible' });
        return;
      }

      // Get tenant to check operating hours configuration
      const tenant = await TenantModel.findById(tenantId);

      // Operating hours must be configured - use defaults if not set (temporary)
      let open = '06:00';
      let close = '22:00';
      const targetDayOfWeek = targetDate.getUTCDay(); // 0 = Sunday, 6 = Saturday

      if (tenant?.config?.operatingHours) {
        const operatingHours = tenant.config.operatingHours;

        // Try new format first: schedule array
        if (operatingHours.schedule && Array.isArray(operatingHours.schedule) && operatingHours.schedule.length > 0) {
          const daySchedule = operatingHours.schedule.find(s => s.dayOfWeek === targetDayOfWeek);

          if (daySchedule) {
            open = daySchedule.open;
            close = daySchedule.close;
          } else {
            // Day not found in schedule, center is closed on this day
            res.json({
              courtId: court._id.toString(),
              date: targetDate.toISOString().split('T')[0],
              availableSlots: [],
              bookedSlots: [],
              message: 'El centro no opera en este día',
            });
            return;
          }
        }
        // Legacy format: single open/close with daysOfWeek
        else if (operatingHours.open && operatingHours.close) {
          open = operatingHours.open;
          close = operatingHours.close;

          // Check if day is in daysOfWeek (if specified)
          if (operatingHours.daysOfWeek && operatingHours.daysOfWeek.length > 0) {
            if (!operatingHours.daysOfWeek.includes(targetDayOfWeek)) {
              res.json({
                courtId: court._id.toString(),
                date: targetDate.toISOString().split('T')[0],
                availableSlots: [],
                bookedSlots: [],
                message: 'El centro no opera en este día',
              });
              return;
            }
          }
        } else {
          // Log warning but use defaults
          console.warn(`Tenant ${tenantId} does not have operating hours configured. Using defaults: ${open} - ${close}`);
        }
      } else {
        // Log warning but use defaults
        console.warn(`Tenant ${tenantId} does not have operating hours configured. Using defaults: ${open} - ${close}`);
      }

      const [openHour] = open.split(':').map(Number);
      const [closeHour] = close.split(':').map(Number);

      // Validate operating hours
      if (isNaN(openHour) || openHour < 0 || openHour >= 24) {
        res.status(400).json({ error: 'Hora de apertura inválida en la configuración del centro' });
        return;
      }

      if (isNaN(closeHour) || closeHour <= 0 || closeHour > 24) {
        res.status(400).json({ error: 'Hora de cierre inválida en la configuración del centro' });
        return;
      }

      if (openHour >= closeHour) {
        res.status(400).json({ error: 'La hora de apertura debe ser anterior a la hora de cierre' });
        return;
      }

      const startHour = openHour;
      const endHour = closeHour;

      // Get all bookings for this specific court on this date
      // We need to check both court_rental and lessons that have this court assigned
      // Get all bookings for this specific court on this date
      // We need to check both court_rental and lessons that have this court assigned
      // AND now blocked schedules for this court
      const bookings = await BookingModel.find({
        tenantId: new Types.ObjectId(tenantId),
        courtId: new Types.ObjectId(courtId),
        status: { $in: ['confirmed', 'pending'] },
        $or: [
          // Court rentals: check bookingDate
          {
            serviceType: 'court_rental',
            bookingDate: {
              $gte: targetDate,
              $lt: nextDay,
            },
          },
          // Lessons: we'll check schedule times after populating
          {
            scheduleId: { $exists: true },
          },
        ],
      })
        .populate('scheduleId')
        .lean();

      // Generate available time slots based on operating hours
      // operatingHours are in local time of the tenant, so we generate slots in local time
      const availableSlots: string[] = [];
      const bookedSlots = new Set<string>();

      // Mark booked slots - bookings are stored in UTC, convert to local time for comparison
      // operatingHours are in local time, so we need to compare in local time
      // Mark booked slots from Bookings
      bookings.forEach((booking) => {
        let bookingTime: Date | null = null;

        if (booking.serviceType === 'court_rental' && booking.bookingDate) {
          // Court rental: use bookingDate
          bookingTime = new Date(booking.bookingDate);
        } else if (booking.scheduleId && (booking.scheduleId as any).startTime) {
          // Lesson: use schedule startTime
          const schedule = booking.scheduleId as any;
          const scheduleStart = new Date(schedule.startTime);
          // Check if schedule is on the target date
          const scheduleDate = new Date(Date.UTC(
            scheduleStart.getUTCFullYear(),
            scheduleStart.getUTCMonth(),
            scheduleStart.getUTCDate(),
            0, 0, 0, 0
          ));
          if (scheduleDate.getTime() === targetDate.getTime()) {
            bookingTime = scheduleStart;
          }
        }

        if (bookingTime) {
          // Convert UTC booking to local time (Colombia UTC-5)
          const hour = bookingTime.getUTCHours();
          bookedSlots.add(`${hour.toString().padStart(2, '0')}:00`);
        }
      });
      const queryStart = targetDate;
      const queryEnd = nextDay;

      const blockedSchedules = await ScheduleModel.find({
        tenantId: new Types.ObjectId(tenantId),
        courtId: new Types.ObjectId(courtId),
        isBlocked: true,
        startTime: {
          $gte: queryStart,
          $lt: queryEnd,
        }
      }).lean();

      blockedSchedules.forEach((schedule) => {
        const scheduleStart = new Date(schedule.startTime);
        const hour = scheduleStart.getUTCHours();
        bookedSlots.add(`${hour.toString().padStart(2, '0')}:00`);
      });

      // Get available schedules and validate against court_rental bookings
      const availableSchedules = await ScheduleModel.find({
        tenantId: new Types.ObjectId(tenantId),
        courtId: new Types.ObjectId(courtId),
        isAvailable: true,
        $or: [
          { isBlocked: { $exists: false } },
          { isBlocked: false }
        ],
        startTime: {
          $gte: queryStart,
          $lt: queryEnd,
        }
      }).lean();

      // Validate schedules against court_rental bookings using batch filtering
      const scheduleValidationService = new ScheduleValidationService();
      const validSchedules = await scheduleValidationService.filterSchedulesWithoutConflicts(
        availableSchedules,
        new Types.ObjectId(tenantId)
      );

      // Mark as booked the schedules that were filtered out (have conflicts)
      const invalidScheduleIds = new Set(
        availableSchedules
          .filter(s => !validSchedules.some(vs => vs._id.toString() === s._id.toString()))
          .map(s => s._id.toString())
      );

      availableSchedules.forEach((schedule) => {
        if (invalidScheduleIds.has(schedule._id.toString())) {
          const scheduleStart = new Date(schedule.startTime);
          const hour = scheduleStart.getUTCHours();
          bookedSlots.add(`${hour.toString().padStart(2, '0')}:00`);
        }
      });

      const courtBlocks = await CourtBlockModel.find({
        tenantId: new Types.ObjectId(tenantId),
        courtId: new Types.ObjectId(courtId),
        startTime: { $lt: queryEnd },
        endTime: { $gt: queryStart },
      }).lean();

      for (let hour = 0; hour < 24; hour++) {
        const slotStart = new Date(targetDate.getTime() + hour * 60 * 60 * 1000);
        const slotEnd = new Date(slotStart.getTime() + 60 * 60 * 1000);
        if (courtBlocks.some(block => block.startTime < slotEnd && block.endTime > slotStart)) {
          bookedSlots.add(`${hour.toString().padStart(2, '0')}:00`);
        }
      }

      // Generate all possible slots based on operating hours (in local time)     
      for (let hour = startHour; hour < endHour; hour++) {
        const slot = `${hour.toString().padStart(2, '0')}:00`;
        if (!bookedSlots.has(slot)) {
          availableSlots.push(slot);
        }
      }
      res.json({
        courtId: court._id.toString(),
        date: targetDate.toISOString().split('T')[0],
        availableSlots,
        bookedSlots: Array.from(bookedSlots),
      });
    } catch (error) {
      console.error('Error getting court available slots:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get available courts for the active tenant
   * TEN-96: MT-FRONT-005
   * GET /api/student-dashboard/courts
   */
  getCourts = async (req: AuthenticatedRequest, res: Response): Promise<void> => {
    try {
      const tenantId = req.tenantId;
      if (!tenantId) {
        res.status(400).json({ error: 'Tenant ID requerido. Selecciona un centro primero.' });
        return;
      }

      const courts = await CourtModel.find({
        tenantId: new Types.ObjectId(tenantId),
        isActive: true,
      })
        .sort({ name: 1 })
        .lean();

      const items = courts.map((court) => ({
        id: court._id.toString(),
        name: court.name,
        type: court.type,
        pricePerHour: court.price || 0,
        description: court.description || null,
        features: court.features || [],
      }));

      res.json({ items });
    } catch (error) {
      console.error('Error getting courts:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get user preferences (favorite professors and tenants)
   * GET /api/student-dashboard/preferences
   */
  getPreferences = async (req: AuthenticatedRequest, res: Response): Promise<void> => {
    try {
      const authUser = req.user;
      if (!authUser) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      // Get or create preferences
      let preferences = await UserPreferencesModel.findOne({ userId: authUser.id }).populate([
        { path: 'favoriteProfessors', select: 'name email specialties' },
        { path: 'favoriteTenants', select: 'name slug config isActive' },
      ]);

      if (!preferences) {
        // Create default preferences
        preferences = await UserPreferencesModel.create({
          userId: new Types.ObjectId(authUser.id),
          favoriteProfessors: [],
          favoriteTenants: [],
        });
      }

      res.json({
        favoriteProfessors: preferences.favoriteProfessors.map((prof: any) => ({
          id: prof._id.toString(),
          name: prof.name,
          email: prof.email,
          specialties: prof.specialties || [],
        })),
        favoriteTenants: preferences.favoriteTenants.map((tenant: any) => ({
          id: tenant._id.toString(),
          name: tenant.name,
          slug: tenant.slug,
          logo: tenant.config?.logo || null,
          isActive: tenant.isActive,
        })),
      });
    } catch (error) {
      console.error('Error getting preferences:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Add professor to favorites
   * POST /api/student-dashboard/preferences/favorite-professor
   */
  addFavoriteProfessor = async (req: AuthenticatedRequest, res: Response): Promise<void> => {
    try {
      const authUser = req.user;
      if (!authUser) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      const { professorId } = req.body;
      if (!professorId) {
        res.status(400).json({ error: 'professorId es requerido' });
        return;
      }

      // Validate professor exists
      const professor = await ProfessorModel.findById(professorId);
      if (!professor) {
        res.status(404).json({ error: 'Profesor no encontrado' });
        return;
      }

      // Get or create preferences
      let preferences = await UserPreferencesModel.findOne({ userId: new Types.ObjectId(authUser.id) });
      if (!preferences) {
        preferences = await UserPreferencesModel.create({
          userId: new Types.ObjectId(authUser.id),
          favoriteProfessors: [],
          favoriteTenants: [],
        });
      }

      // Add professor if not already in favorites
      const professorObjectId = new Types.ObjectId(professorId);
      if (!preferences.favoriteProfessors.some((id) => id.equals(professorObjectId))) {
        preferences.favoriteProfessors.push(professorObjectId);
        await preferences.save();
      }

      res.json({ message: 'Profesor agregado a favoritos', professorId });
    } catch (error) {
      console.error('Error adding favorite professor:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Remove professor from favorites
   * DELETE /api/student-dashboard/preferences/favorite-professor/:professorId
   */
  removeFavoriteProfessor = async (req: AuthenticatedRequest, res: Response): Promise<void> => {
    try {
      const authUser = req.user;
      if (!authUser) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      const { professorId } = req.params;
      if (!professorId) {
        res.status(400).json({ error: 'professorId es requerido' });
        return;
      }

      const preferences = await UserPreferencesModel.findOne({ userId: new Types.ObjectId(authUser.id) });
      if (!preferences) {
        res.status(404).json({ error: 'Preferencias no encontradas' });
        return;
      }

      const professorObjectId = new Types.ObjectId(professorId);
      preferences.favoriteProfessors = preferences.favoriteProfessors.filter(
        (id) => !id.equals(professorObjectId),
      );
      await preferences.save();

      res.json({ message: 'Profesor eliminado de favoritos', professorId });
    } catch (error) {
      console.error('Error removing favorite professor:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Add tenant to favorites
   * POST /api/student-dashboard/preferences/favorite-tenant
   */
  addFavoriteTenant = async (req: AuthenticatedRequest, res: Response): Promise<void> => {
    try {
      const authUser = req.user;
      if (!authUser) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      const { tenantId } = req.body;
      if (!tenantId) {
        res.status(400).json({ error: 'tenantId es requerido' });
        return;
      }

      const student = await StudentModel.findOne({ authUserId: authUser.id });
      if (!student || !(await this.tenantService.isStudentMember(student._id.toString(), tenantId))) {
        res.status(403).json({ success: false, message: NOT_A_MEMBER });
        return;
      }

      // Validate tenant exists
      const tenant = await TenantModel.findById(tenantId);
      if (!tenant) {
        res.status(404).json({ error: 'Centro no encontrado' });
        return;
      }

      // Get or create preferences
      let preferences = await UserPreferencesModel.findOne({ userId: new Types.ObjectId(authUser.id) });
      if (!preferences) {
        preferences = await UserPreferencesModel.create({
          userId: new Types.ObjectId(authUser.id),
          favoriteProfessors: [],
          favoriteTenants: [],
        });
      }

      // Add tenant if not already in favorites
      const tenantObjectId = new Types.ObjectId(tenantId);
      if (!preferences.favoriteTenants.some((id) => id.equals(tenantObjectId))) {
        preferences.favoriteTenants.push(tenantObjectId);
        await preferences.save();
      }

      res.json({ message: 'Centro agregado a favoritos', tenantId });
    } catch (error) {
      console.error('Error adding favorite tenant:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Remove tenant from favorites
   * DELETE /api/student-dashboard/preferences/favorite-tenant/:tenantId
   */
  removeFavoriteTenant = async (req: AuthenticatedRequest, res: Response): Promise<void> => {
    try {
      const authUser = req.user;
      if (!authUser) {
        res.status(401).json({ error: 'No autenticado' });
        return;
      }

      const { tenantId } = req.params;
      if (!tenantId) {
        res.status(400).json({ error: 'tenantId es requerido' });
        return;
      }

      const preferences = await UserPreferencesModel.findOne({ userId: new Types.ObjectId(authUser.id) });
      if (!preferences) {
        res.status(404).json({ error: 'Preferencias no encontradas' });
        return;
      }

      const tenantObjectId = new Types.ObjectId(tenantId);
      preferences.favoriteTenants = preferences.favoriteTenants.filter(
        (id) => !id.equals(tenantObjectId),
      );
      await preferences.save();

      res.json({ message: 'Centro eliminado de favoritos', tenantId });
    } catch (error) {
      console.error('Error removing favorite tenant:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Get the active tenant for the current student
   * Returns the first favorite tenant (no longer uses activeTenantId)
   * GET /api/student-dashboard/active-tenant
   */
  getActiveTenant = async (req: AuthenticatedRequest, res: Response): Promise<void> => {
    try {
      const firebaseUid = req.user?.uid;
      if (!firebaseUid) {
        res.status(401).json({ error: 'Usuario no autenticado' });
        return;
      }

      const authUser = await AuthUserModel.findOne({ firebaseUid });
      if (!authUser) {
        res.status(404).json({ error: 'Usuario no encontrado' });
        return;
      }

      // Get preferences and find first favorite tenant
      const preferences = await UserPreferencesModel.findOne({ userId: authUser._id })
        .populate({
          path: 'favoriteTenants',
          select: 'name slug config isActive',
        });

      if (!preferences || !preferences.favoriteTenants || preferences.favoriteTenants.length === 0) {
        res.status(404).json({ error: 'No hay centro favorito configurado' });
        return;
      }

      // Get first favorite tenant
      const firstFavorite = preferences.favoriteTenants[0] as any;
      if (!firstFavorite) {
        res.status(404).json({ error: 'No hay centro favorito configurado' });
        return;
      }

      res.json({
        tenantId: firstFavorite._id.toString(),
        tenantName: firstFavorite.name,
        tenantSlug: firstFavorite.slug,
        logo: firstFavorite.config?.logo || null,
        config: toSafeTenantConfig(firstFavorite.config),
        isActive: firstFavorite.isActive,
      });
    } catch (error) {
      console.error('Error getting active tenant:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * Set the active tenant for the current student
   * Adds tenant to favorites and moves it to the first position (no longer uses activeTenantId)
   * POST /api/student-dashboard/active-tenant
   * Body: { tenantId: string }
   */
  setActiveTenant = async (req: AuthenticatedRequest, res: Response): Promise<void> => {
    try {
      const firebaseUid = req.user?.uid;
      if (!firebaseUid) {
        res.status(401).json({ error: 'Usuario no autenticado' });
        return;
      }

      const { tenantId } = req.body;
      if (!tenantId) {
        res.status(400).json({ error: 'tenantId es requerido' });
        return;
      }

      const authUser = await AuthUserModel.findOne({ firebaseUid });
      if (!authUser) {
        res.status(404).json({ error: 'Usuario no encontrado' });
        return;
      }

      const student = await StudentModel.findOne({ authUserId: authUser._id });
      if (!student) {
        res.status(404).json({ error: 'Perfil de estudiante no encontrado' });
        return;
      }

      // Validate tenant exists
      const tenant = await TenantModel.findById(tenantId);
      if (!tenant) {
        res.status(404).json({ error: 'Centro no encontrado' });
        return;
      }

      if (!(await this.tenantService.isStudentMember(student._id.toString(), tenantId))) {
        res.status(403).json({ success: false, message: NOT_A_MEMBER });
        return;
      }

      // Get or create preferences
      let preferences = await UserPreferencesModel.findOne({ userId: authUser._id });
      if (!preferences) {
        preferences = await UserPreferencesModel.create({
          userId: authUser._id,
          favoriteProfessors: [],
          favoriteTenants: [],
        });
      }

      const tenantObjectId = new Types.ObjectId(tenantId);

      // When selecting a tenant, it becomes the ONLY favorite
      // This ensures only one center has the heart icon at a time
      preferences.favoriteTenants = [tenantObjectId];
      await preferences.save();

      res.json({
        message: 'Centro configurado',
        tenantId,
        tenantName: tenant.name,
      });
    } catch (error) {
      console.error('Error setting active tenant:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  /**
   * GET /api/student-dashboard/payments/history
   * Get student payment history with filters
   */
  public getPaymentHistory = async (req: AuthenticatedRequest, res: Response) => {
    try {
      const firebaseUid = req.user?.uid;
      if (!firebaseUid) {
        return res.status(401).json({ error: 'Usuario no autenticado' });
      }

      const { from, to, status } = req.query;

      const authUser = await AuthUserModel.findOne({ firebaseUid });
      if (!authUser) {
        return res.status(404).json({ error: 'Usuario no encontrado' });
      }

      const student = await StudentModel.findOne({ authUserId: authUser._id });
      if (!student) {
        return res.status(404).json({ error: 'Perfil de estudiante no encontrado' });
      }

      const query: any = { studentId: student._id };

      // Optional tenant filtering
      if (req.tenantId) {
        query.tenantId = new Types.ObjectId(req.tenantId);
      }

      // Date filtering
      if (from || to) {
        query.date = {};
        if (from) query.date.$gte = new Date(from as string);
        if (to) query.date.$lte = new Date(to as string);
      }

      // Status filtering
      if (status) {
        query.status = status;
      }

      const payments = await PaymentModel.find(query)
        .populate('professorId', 'name')
        .populate('tenantId', 'name')
        .sort({ date: -1 })
        .limit(100);

      const items = payments.map(p => ({
        id: p._id,
        amount: p.amount,
        date: p.date,
        status: p.status,
        method: p.method,
        description: p.description,
        professorName: (p.professorId as any)?.name || 'N/A',
        tenantName: (p.tenantId as any)?.name || 'N/A',
      }));

      res.json({ items });
    } catch (error) {
      console.error('Error getting payment history:', error);
      res.status(500).json({ error: 'Error interno del servidor' });
    }
  };

  public getBalanceMovements = async (req: AuthenticatedRequest, res: Response) => {
    try {
      const query = BalanceMovementsQuerySchema.safeParse(req.query);
      if (!query.success) {
        return sendValidationError(res, query.error);
      }
      const { tenantId } = req;
      if (!tenantId || !Types.ObjectId.isValid(tenantId)) {
        return res.status(400).json({ success: false, message: 'Tenant ID requerido' });
      }
      const student = await this.findStudent(req);
      if (!student) {
        return res.status(404).json({ success: false, message: 'Perfil de estudiante no encontrado' });
      }

      const data = await this.balanceService.listMovements(
        { ...query.data, tenantId, studentId: student._id.toString() },
        'student'
      );
      return res.json({ success: true, data, message: 'Movimientos de saldo' });
    } catch (error) {
      this.cancellationLogger.error('Error listing balance movements', { error: (error as Error).message });
      return res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };

  private async findStudent(req: Request) {
    const authUser = await AuthUserModel.findOne({ firebaseUid: req.user?.uid });
    return authUser ? StudentModel.findOne({ authUserId: authUser._id }) : null;
  }

  private async findMemberTenantIds(req: Request): Promise<string[]> {
    const student = await this.findStudent(req);
    return student ? this.tenantService.getStudentTenantIds(student._id.toString()) : [];
  }

  /**
   * Une al alumno a un club con el código que comparte el administrador.
   * POST /api/student-dashboard/tenants/join
   */
  joinTenantByCode = async (req: Request, res: Response): Promise<void> => {
    try {
      const code: unknown = req.body?.code;
      const student = await this.findStudent(req);
      const tenant =
        student && typeof code === 'string' && code.trim()
          ? await this.tenantService.joinStudentByCode(student._id.toString(), code)
          : null;

      if (!tenant) {
        res.status(403).json({ success: false, message: 'Código de club no válido' });
        return;
      }

      res.json({ success: true, data: tenant });
    } catch (error) {
      console.error('Error joining tenant by code:', error);
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };

  getTenantDirectory = async (_req: Request, res: Response): Promise<void> => {
    try {
      res.json({ success: true, data: await this.tenantService.listDirectory() });
    } catch (error) {
      console.error('Error getting tenant directory:', error);
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };

  joinTenantFromDirectory = async (req: Request, res: Response): Promise<void> => {
    try {
      const params = JoinTenantParamsSchema.safeParse(req.params);
      if (!params.success) {
        res.status(400).json({ success: false, message: 'Club no válido', errors: params.error.issues });
        return;
      }
      const student = await this.findStudent(req);
      if (!student) {
        res.status(403).json({ success: false, message: 'Perfil de alumno no encontrado' });
        return;
      }
      const joined = await this.tenantService.joinStudentToDirectoryTenant(
        student._id.toString(),
        params.data.tenantId,
      );
      if (!joined) {
        res.status(404).json({ success: false, message: 'Club no encontrado' });
        return;
      }
      res.status(joined.created ? 201 : 200).json({
        success: true,
        data: { tenantId: joined.id, name: joined.name },
      });
    } catch (error) {
      if (error instanceof TenantMembershipLimitError) {
        res.status(409).json({ success: false, message: error.message });
        return;
      }
      console.error('Error joining tenant from directory:', error);
      res.status(500).json({ success: false, message: 'Error interno del servidor' });
    }
  };
}
