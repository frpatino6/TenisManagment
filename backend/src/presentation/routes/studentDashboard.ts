import { Router } from 'express';
import rateLimit from 'express-rate-limit';
import { StudentDashboardController } from '../../application/controllers/StudentDashboardController';
import { firebaseAuthMiddleware } from '../../application/middleware/firebaseAuth';
import { requireRole } from '../../application/middleware/auth';
import {
  extractTenantId,
  requireActiveTenant,
  requireTenantAccessIfPresent,
} from '../../application/middleware/tenant';
import { requireActiveClub } from '../../application/middleware/requireActiveClub';
import { TenantService } from '../../application/services/TenantService';

const router = Router();
const tenantService = new TenantService();
const requireClubMember = requireTenantAccessIfPresent(tenantService, { allowInactive: true });
const requireActiveTenantStatus = requireActiveTenant(tenantService);
const controller = new StudentDashboardController();
const joinLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 10,
  skipSuccessfulRequests: true,
  keyGenerator: (req) => req.user?.id ?? req.ip ?? '',
  message: { success: false, message: 'Demasiados intentos. Espera 15 minutos.' },
});
const directoryLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 60,
  keyGenerator: (req) => req.user?.id ?? req.ip ?? '',
  message: { success: false, message: 'Demasiadas peticiones. Intenta más tarde.' },
});
const joinTenantLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 20,
  keyGenerator: (req) => req.user?.id ?? req.ip ?? '',
  message: { success: false, message: 'Demasiados intentos. Espera 15 minutos.' },
});

// All routes use Firebase authentication
router.use(firebaseAuthMiddleware);
// Extract tenant ID from X-Tenant-ID header
router.use(extractTenantId);

// Student dashboard endpoints
router.get('/activities', requireClubMember, controller.getRecentActivities);
router.get('/me', requireClubMember, controller.getStudentInfo);
router.get('/professors', requireClubMember, controller.getProfessors);
router.get('/available-schedules', requireClubMember, controller.getAvailableSchedules); // Legacy endpoint
router.get('/professors/:professorId/schedules', requireClubMember, controller.getProfessorSchedules); // TEN-90: Horarios agrupados por centro
router.get('/tenants/:tenantId/schedules', requireClubMember, controller.getTenantSchedules); // TEN-90: Horarios de un centro
router.get('/all-available-schedules', requireClubMember, controller.getAllAvailableSchedules); // TEN-90: Todos los horarios disponibles agrupados
router.post('/tenants/join', joinLimiter, controller.joinTenantByCode);
router.get('/tenants/directory', requireRole('student'), directoryLimiter, controller.getTenantDirectory);
router.post('/tenants/:tenantId/join', requireRole('student'), joinTenantLimiter, controller.joinTenantFromDirectory);
router.get('/tenants', controller.getMyTenants); // TEN-91: Tenants del estudiante
router.get('/tenants/available', controller.getAvailableTenants); // TEN-91: Todos los centros disponibles
router.get('/courts', requireClubMember, controller.getCourts); // TEN-96: Canchas disponibles del centro activo
router.get('/courts/:courtId/available-slots', requireClubMember, controller.getCourtAvailableSlots); // Horarios disponibles de una cancha
router.get('/bookings', requireClubMember, controller.getBookings);
router.get(
  '/bookings/:id/cancellation-preview',
  requireRole('student'),
  requireClubMember,
  requireActiveClub,
  requireActiveTenantStatus,
  controller.getCancellationPreview,
);
router.post(
  '/bookings/:id/cancel',
  requireRole('student'),
  requireClubMember,
  requireActiveClub,
  requireActiveTenantStatus,
  controller.cancelBooking,
);
router.post('/book-lesson', requireClubMember, requireActiveTenantStatus, controller.bookLesson);
router.post('/book-court', requireClubMember, requireActiveTenantStatus, controller.bookCourt);
router.get('/payments/history', requireClubMember, controller.getPaymentHistory);
router.get('/balance-movements', requireRole('student'), requireClubMember, controller.getBalanceMovements);

// Preferences endpoints (TEN-95)
router.get('/preferences', controller.getPreferences);
router.post('/preferences/favorite-professor', controller.addFavoriteProfessor);
router.delete('/preferences/favorite-professor/:professorId', controller.removeFavoriteProfessor);
router.post('/preferences/favorite-tenant', controller.addFavoriteTenant);
router.delete('/preferences/favorite-tenant/:tenantId', controller.removeFavoriteTenant);

// Active Tenant endpoints
router.get('/active-tenant', controller.getActiveTenant);
router.post('/active-tenant', controller.setActiveTenant);

export default router;
