import { Router } from 'express';
import { PaymentController } from '../../application/controllers/PaymentController';
import { TenantService } from '../../application/services/TenantService';
import { firebaseAuthMiddleware } from '../../application/middleware/firebaseAuth';
import {
  extractTenantId,
  requireActiveTenant,
  requireTenantAccess,
} from '../../application/middleware/tenant';
import { WompiAdapter } from '../../infrastructure/services/payment/adapters/WompiAdapter';

const router = Router();
const tenantService = new TenantService();
const requireClubMember = requireTenantAccess(tenantService, { allowInactive: true });
const requireActiveTenantStatus = requireActiveTenant(tenantService);
const controller = new PaymentController(new WompiAdapter());

// Inicializar pago (Usuario autenticado con Firebase)
router.post(
  '/init',
  firebaseAuthMiddleware,
  extractTenantId,
  requireClubMember,
  requireActiveTenantStatus,
  controller.initPayment,
);
router.get(
  '/transaction-status',
  firebaseAuthMiddleware,
  extractTenantId,
  requireClubMember,
  controller.getTransactionStatus,
);

// Webhook Wompi
router.post('/webhooks/wompi', controller.wompiWebhook);
router.get('/webhooks/wompi', (_req, res) => res.status(200).json({ status: 'ok' }));

export default router;
