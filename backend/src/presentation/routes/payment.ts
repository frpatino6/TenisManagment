import { Router } from 'express';
import { PaymentController } from '../../application/controllers/PaymentController';
import { TenantService } from '../../application/services/TenantService';
import { firebaseAuthMiddleware } from '../../application/middleware/firebaseAuth';
import { extractTenantId, requireTenantAccess } from '../../application/middleware/tenant';
import { WompiAdapter } from '../../infrastructure/services/payment/adapters/WompiAdapter';

const router = Router();
const requireClubMember = requireTenantAccess(new TenantService());
const controller = new PaymentController(new WompiAdapter());

// Inicializar pago (Usuario autenticado con Firebase)
router.post('/init', firebaseAuthMiddleware, extractTenantId, requireClubMember, controller.initPayment);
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
