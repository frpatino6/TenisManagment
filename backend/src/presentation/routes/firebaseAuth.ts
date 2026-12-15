import { Router } from 'express';
import { FirebaseAuthController } from '../../application/controllers/FirebaseAuthController';
import {
  firebaseAuthMiddleware,
  firebaseTokenMiddleware,
} from '../../application/middleware/firebaseAuth';
import { validateBody } from '../../application/middleware/validation';
import { FirebaseRegisterSchema } from '../../application/dtos/auth';

const router = Router();
const firebaseAuthController = new FirebaseAuthController();

// Verificar token de Firebase
router.post('/verify', firebaseAuthController.verifyToken);

// Registrar usuario con email/contraseña
router.post(
  '/register',
  firebaseTokenMiddleware,
  validateBody(FirebaseRegisterSchema),
  firebaseAuthController.registerUser
);

// Obtener información del usuario autenticado
router.get('/me', firebaseAuthMiddleware, firebaseAuthController.getMe);

export default router;
