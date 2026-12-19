/**
 * Admin Routes - Super Admin Endpoints
 * TEN-87: MT-BACK-005
 *
 * Rutas para que Super Admin gestione tenants
 */

import { Router } from 'express';
import { SuperAdminController } from '../../application/controllers/SuperAdminController';
import { TenantService } from '../../application/services/TenantService';
import { firebaseAuthMiddleware } from '../../application/middleware/firebaseAuth';
import { requireSuperAdmin } from '../../application/middleware/auth';
import { OwnerPanelController } from '../../application/controllers/OwnerPanelController';
import { createOwnerPanelUseCases } from '../../infrastructure/di/ownerPanelFactory';

const router = Router();
const tenantService = new TenantService();
const ownerPanelUseCases = createOwnerPanelUseCases();
const controller = new SuperAdminController(tenantService, undefined, ownerPanelUseCases.recordAudit);
const ownerPanelController = new OwnerPanelController(ownerPanelUseCases);

// Todas las rutas requieren autenticación y rol de Super Admin
router.use(firebaseAuthMiddleware);
router.use(requireSuperAdmin);

// CRUD de tenants
router.post('/tenants', controller.createTenant);
router.post('/tenants/:id/admin-invite', controller.resendAdminInvite);
router.get('/tenants', controller.listTenants);
router.get('/tenants/:id', controller.getTenant);
router.put('/tenants/:id', controller.updateTenant);
router.patch('/tenants/:id/activate', controller.activateTenant);
router.patch('/tenants/:id/deactivate', controller.deactivateTenant);

// Métricas globales
router.get('/metrics', controller.getGlobalMetrics);

router.get('/leads', ownerPanelController.listLeads);
router.patch('/leads/:id/status', ownerPanelController.updateLeadStatus);

router.get('/audit', ownerPanelController.listAudit);

export default router;
