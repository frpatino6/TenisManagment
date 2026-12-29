/**
 * Tenant Routes - Tenant Admin Endpoints
 * TEN-88: MT-BACK-006
 *
 * Rutas para que Tenant Admin gestione su centro
 */

import { Router } from 'express';
import { TenantAdminController } from '../../application/controllers/TenantAdminController';
import { CourtAdminController } from '../../application/controllers/CourtAdminController';
import { TenantService } from '../../application/services/TenantService';
import { firebaseAuthMiddleware } from '../../application/middleware/firebaseAuth';
import { requireRole } from '../../application/middleware/auth';
import { extractTenantId, requireTenantAccess } from '../../application/middleware/tenant';

const router = Router();
const tenantService = new TenantService();
const controller = new TenantAdminController(tenantService);
const courtAdminController = new CourtAdminController();

// Todas las rutas requieren autenticación Firebase y rol tenant_admin
router.use(firebaseAuthMiddleware);
router.use(requireRole('tenant_admin'));

// GET /me no requiere X-Tenant-ID porque obtiene el tenant directamente del admin
router.get('/me', controller.getTenantInfo);
router.get('/onboarding', controller.getOnboardingStatus);

// Las demás rutas requieren X-Tenant-ID header
router.use(extractTenantId);
router.use(requireTenantAccess(tenantService));

// Código para que los alumnos se unan al club
router.get('/join-code', controller.getJoinCode);
router.post('/join-code/regenerate', controller.regenerateJoinCode);

router.patch('/directory-listing', controller.updateDirectoryListing);

// Configuración del centro
router.put('/me', controller.updateTenantConfig);
router.put('/operating-hours', controller.updateOperatingHours);
router.get('/payment-settings', controller.getPaymentSettings);
router.put('/payment-settings', controller.updatePaymentSettings);

// Gestión de profesores
router.get('/professors', controller.listProfessors);
router.post('/professors/invite', controller.inviteProfessor);
router.patch('/professors/:id/activate', controller.activateProfessor);
router.patch('/professors/:id/deactivate', controller.deactivateProfessor);
router.put('/professors/:id', controller.updateProfessor);

// Gestión de canchas
router.get('/courts', controller.listCourts);
router.get('/courts/calendar', courtAdminController.getCalendar);
router.post('/courts', controller.createCourt);
router.put('/courts/:id', controller.updateCourt);
router.delete('/courts/:id', courtAdminController.deleteCourt);
router.post('/courts/:id/blocks', courtAdminController.createBlock);
router.get('/courts/:id/blocks', courtAdminController.listBlocks);
router.delete('/courts/:id/blocks/:blockId', courtAdminController.deleteBlock);

// Gestión de pagos (transacciones)
router.get('/payments', controller.listPayments);
router.patch('/payments/:id/confirm', controller.confirmManualPayment);

// Métricas y reportes del centro
router.get('/metrics', controller.getMetrics);
router.get('/analytics/overview', controller.getAnalyticsOverview);
router.get('/reports/debts', controller.getDebtReport);
router.get('/reports/day-summary', controller.getDaySummary);

// Gestión de reservas
router.get('/bookings', controller.listBookings);
router.get('/bookings/calendar', controller.getBookingCalendar);
router.get('/bookings/stats', controller.getBookingStats);
router.get('/bookings/:id', controller.getBookingDetails);
router.patch('/bookings/:id/cancel', controller.cancelBooking);
router.patch('/bookings/:id/confirm', controller.confirmBooking);
router.patch('/bookings/:id/reschedule', controller.rescheduleBooking);

// Gestión de estudiantes
router.get('/students', controller.listStudents);
router.get('/students/:id', controller.getStudentDetails);
router.patch('/students/:id/balance', controller.updateStudentBalance);
router.get('/students/:id/balance-movements', controller.listStudentBalanceMovements);

export default router;

