import { Router } from 'express';
import { ProfessorDashboardController } from '../../application/controllers/ProfessorDashboardController';
import { firebaseAuthMiddleware } from '../../application/middleware/firebaseAuth';
import { extractTenantId, requireTenantAccessIfPresent } from '../../application/middleware/tenant';
import { TenantService } from '../../application/services/TenantService';

const router = Router();
const requireClubMember = requireTenantAccessIfPresent(new TenantService());
const professorDashboardController = new ProfessorDashboardController();

// Aplicar middleware de autenticación a todas las rutas
router.use(firebaseAuthMiddleware);
// Extract tenant ID from X-Tenant-ID header
router.use(extractTenantId);

// Obtener información del profesor
router.get('/me', requireClubMember, professorDashboardController.getProfessorInfo);

// Obtener lista de estudiantes
router.get('/students', requireClubMember, professorDashboardController.getStudents);

// Obtener horarios por fecha específica
router.get('/schedule/by-date', requireClubMember, professorDashboardController.getScheduleByDate);

// Obtener horarios de hoy
router.get('/schedule/today', requireClubMember, professorDashboardController.getTodaySchedule);

// Obtener horarios de la semana
router.get('/schedule/week', requireClubMember, professorDashboardController.getWeekSchedule);

// Obtener estadísticas de ganancias
router.get('/earnings', requireClubMember, professorDashboardController.getEarningsStats);

// Obtener tenants del profesor
router.get('/tenants', professorDashboardController.getMyTenants); // TEN-91: Tenants del profesor

// Obtener y configurar tenant favorito
router.get('/active-tenant', professorDashboardController.getActiveTenant);
router.post('/active-tenant', professorDashboardController.setActiveTenant);

// Unirse a un centro (self-service)
// TODO: TEN-108 - This will change when tenant admin module is implemented
router.post('/tenants/join', professorDashboardController.joinTenant);

// Actualizar perfil del profesor
router.put('/profile', requireClubMember, professorDashboardController.updateProfile);

// Confirmar clase
router.put('/schedule/:classId/confirm', requireClubMember, professorDashboardController.confirmClass);

// Cancelar clase (misma lógica que cancel-booking)
router.put('/schedule/:scheduleId/cancel', requireClubMember, professorDashboardController.cancelBooking);

// Create a new schedule
router.post('/schedules', requireClubMember, professorDashboardController.createSchedule);

// Create multiple schedules in batch
router.post('/schedules/batch', requireClubMember, professorDashboardController.createSchedulesBatch);

// Get all schedules for the professor
router.get('/schedules', requireClubMember, professorDashboardController.getMySchedules);

// Delete a schedule
router.delete('/schedules/:scheduleId', requireClubMember, professorDashboardController.deleteSchedule);

// Block a schedule
router.put('/schedules/:scheduleId/block', requireClubMember, professorDashboardController.blockSchedule);

// Unblock a schedule
router.put('/schedules/:scheduleId/unblock', requireClubMember, professorDashboardController.unblockSchedule);

// Complete a class
router.put('/schedules/:scheduleId/complete', requireClubMember, professorDashboardController.completeClass);

// Cancel a booking
router.put('/schedules/:scheduleId/cancel-booking', requireClubMember, professorDashboardController.cancelBooking);

export default router;
