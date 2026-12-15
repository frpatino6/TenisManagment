import { Request, Response, NextFunction } from 'express';
import { Types } from 'mongoose';
import { TournamentModel } from '../../infrastructure/database/models/TournamentModel';
import { Logger } from '../../infrastructure/services/Logger';

const logger = new Logger({ module: 'TournamentMiddleware' });

/** Exige que el torneo de la URL pertenezca al club del request. */
export async function requireTournamentInTenant(req: Request, res: Response, next: NextFunction) {
  const { id } = req.params;

  try {
    const belongs =
      Types.ObjectId.isValid(id) &&
      (await TournamentModel.exists({ _id: id, tenantId: req.tenantId }));

    if (!belongs) {
      return res
        .status(403)
        .json({ success: false, message: 'El torneo no pertenece a este club' });
    }

    next();
  } catch (error) {
    logger.error('Error validating tournament club', {
      tournamentId: id,
      error: error instanceof Error ? error.message : String(error),
    });
    res.status(500).json({ success: false, message: 'Error interno del servidor' });
  }
}
