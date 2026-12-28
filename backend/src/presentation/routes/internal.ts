import { createHash, timingSafeEqual } from 'crypto';
import { NextFunction, Request, RequestHandler, Response, Router } from 'express';
import rateLimit from 'express-rate-limit';
import { createSendRemindersUseCase } from '../../infrastructure/di/notificationsFactory';
import { config } from '../../infrastructure/config';
import { Logger } from '../../infrastructure/services/Logger';

const logger = new Logger({ route: 'internal-jobs' });

const jobsLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 10,
  message: { success: false, message: 'Demasiadas peticiones. Intenta más tarde.' },
});

function matchesJobsSecret(provided: string, expected: string): boolean {
  const providedHash = createHash('sha256').update(provided).digest();
  const expectedHash = createHash('sha256').update(expected).digest();
  return timingSafeEqual(providedHash, expectedHash);
}

const requireJobsSecret: RequestHandler = (req: Request, res: Response, next: NextFunction) => {
  const expected = config.jobs.secret;
  const provided = req.header('x-jobs-secret') ?? '';
  if (!expected || !matchesJobsSecret(provided, expected)) {
    logger.warn('Petición a job interno sin secreto válido', {
      requestId: req.requestId,
      path: req.path,
    });
    res.status(401).json({ success: false, message: 'No autorizado' });
    return;
  }
  next();
};

const router = Router();

router.post('/jobs/send-reminders', requireJobsSecret, jobsLimiter, async (req, res) => {
  try {
    const result = await createSendRemindersUseCase().execute();
    res
      .status(200)
      .json({ success: true, data: result, message: 'Recordatorios procesados' });
  } catch (error) {
    logger.error('Fallo el job de recordatorios', {
      requestId: req.requestId,
      errorName: error instanceof Error ? error.name : String(error),
    });
    res.status(500).json({ success: false, message: 'No se pudieron procesar los recordatorios' });
  }
});

export default router;
