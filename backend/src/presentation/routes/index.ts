import { Router } from 'express';
import auth from './auth';
import publicRoutes from './public';
import analytics from './analytics';
import pricing from './pricing';
import admin from './admin';
import tenant from './tenant';
import config from './config';
import payment from './payment';
import test from './test';
import ranking from './ranking';
import match from './match';
import tournament from './tournament';

const router = Router();

// Placeholder routers to be mounted later
router.get('/', (_req, res) => {
  res.json({ message: 'API ready' });
});

router.use('/auth', auth);
router.use('/public', publicRoutes);
router.use('/professor-dashboard/analytics', analytics);
router.use('/pricing', pricing);
router.use('/admin', admin);
router.use('/tenant', tenant);
router.use('/ranking', ranking);
router.use('/matches', match);
router.use('/tournaments', tournament);
router.use('/config', config);
router.use('/payments', payment);
if (process.env.NODE_ENV !== 'production') {
  router.use('/test', test);
}

export default router;
