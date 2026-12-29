import { Router } from 'express';
import { MatchController } from '../../application/controllers/MatchController';
import { RecordMatchResultUseCase } from '../../application/use-cases/RecordMatchResultUseCase';
import { ResolveMatchUseCase } from '../../application/use-cases/ResolveMatchUseCase';
import { GetPendingMatchesUseCase } from '../../application/use-cases/GetPendingMatchesUseCase';
import { GetClubPendingMatchesUseCase } from '../../application/use-cases/GetClubPendingMatchesUseCase';
import { MongoClubPlayerRepository } from '../../infrastructure/repositories/MongoClubPlayerRepository';
import { RankingService } from '../../application/services/RankingService';
import { MongoMatchRepository } from '../../infrastructure/repositories/MongoMatchRepository';
import { MongoUserRankingRepository } from '../../infrastructure/repositories/MongoUserRankingRepository';
import { extractTenantId, requireTenantAccess } from '../../application/middleware/tenant';
import { TenantService } from '../../application/services/TenantService';
import { firebaseAuthMiddleware } from '../../application/middleware/firebaseAuth';

const router = Router();
const requireClubMember = requireTenantAccess(new TenantService());

// Inyección de dependencias
const matchRepository = new MongoMatchRepository();
const rankingRepository = new MongoUserRankingRepository();
const rankingService = new RankingService(rankingRepository);
const players = new MongoClubPlayerRepository();
const controller = new MatchController(
    new RecordMatchResultUseCase(matchRepository, rankingService, players),
    new ResolveMatchUseCase(matchRepository, rankingService),
    new GetPendingMatchesUseCase(matchRepository, players),
    new GetClubPendingMatchesUseCase(matchRepository, players),
    players
);
const member = [firebaseAuthMiddleware, extractTenantId, requireClubMember];

/**
 * @route POST /api/matches
 * @desc Registrar resultado de partido
 * @access Private
 */
router.post('/', ...member, controller.recordResult);

/** Alumnos del club que se pueden elegir en un partido. */
router.get('/opponents', ...member, controller.getOpponents);

/** Resultados del usuario que esperan confirmación. */
router.get('/pending', ...member, controller.getPending);

router.post('/:id/confirm', ...member, controller.confirm);

router.post('/:id/reject', ...member, controller.reject);

export default router;
