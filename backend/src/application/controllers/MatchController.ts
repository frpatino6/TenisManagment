import { Request, Response } from 'express';
import { Types } from 'mongoose';
import { z } from 'zod';
import { RecordMatchResultUseCase } from '../use-cases/RecordMatchResultUseCase';
import { ResolveMatchUseCase } from '../use-cases/ResolveMatchUseCase';
import { GetPendingMatchesUseCase } from '../use-cases/GetPendingMatchesUseCase';
import { GetClubPendingMatchesUseCase } from '../use-cases/GetClubPendingMatchesUseCase';
import { MatchDecision } from '../use-cases/ResolveMatchUseCase';
import { IClubPlayerRepository } from '../../domain/repositories/IClubPlayerRepository';
import { MatchError } from '../use-cases/MatchError';
import { Logger } from '../../infrastructure/services/Logger';

const objectId = z.string().refine(value => Types.ObjectId.isValid(value), 'Identificador inválido');

const recordSchema = z.object({
    winnerId: objectId,
    loserId: objectId,
    score: z.string().trim().min(1).max(100),
    isTournament: z.boolean().default(false),
    isOffPeak: z.boolean().default(false)
});

interface Actor {
    tenantId: string;
    userId: string;
    role: string;
}

export class MatchController {
    private readonly logger = new Logger({ service: 'MatchController' });

    constructor(
        private readonly recordMatchUseCase: RecordMatchResultUseCase,
        private readonly resolveMatchUseCase: ResolveMatchUseCase,
        private readonly getPendingUseCase: GetPendingMatchesUseCase,
        private readonly getClubPendingUseCase: GetClubPendingMatchesUseCase,
        private readonly players: IClubPlayerRepository
    ) { }

    recordResult = (req: Request, res: Response) => this.handle(req, res, async actor => {
        const parsed = recordSchema.safeParse(req.body);
        if (!parsed.success) {
            return res.status(400).json({ error: 'winnerId, loserId and score are required' });
        }
        const result = await this.recordMatchUseCase.execute({
            ...parsed.data,
            tenantId: actor.tenantId,
            reporterId: actor.userId,
            reporterRole: actor.role
        });
        return res.status(201).json(result);
    });

    confirm = (req: Request, res: Response) => this.resolve(req, res, 'confirmed');

    reject = (req: Request, res: Response) => this.resolve(req, res, 'disputed');

    getPending = (req: Request, res: Response) => this.handle(req, res, async actor => {
        const scope = typeof req.query.scope === 'string' ? req.query.scope : undefined;
        if (scope === 'club') {
            return res.json(await this.getClubPendingUseCase.execute(actor.tenantId, actor.role));
        }
        return res.json(await this.getPendingUseCase.execute(actor.tenantId, actor.userId, actor.role));
    });

    getOpponents = (req: Request, res: Response) => this.handle(req, res, async actor => {
        const players = await this.players.findActivePlayers(actor.tenantId);
        return res.json(players.filter(player => player.userId !== actor.userId));
    });

    private resolve(req: Request, res: Response, decision: MatchDecision) {
        return this.handle(req, res, async actor => {
            const id = objectId.safeParse(req.params.id);
            if (!id.success) {
                return res.status(400).json({ error: 'Identificador inválido' });
            }
            return res.json(await this.resolveMatchUseCase.execute(
                id.data, actor.tenantId, actor.userId, actor.role, decision
            ));
        });
    }

    private async handle(req: Request, res: Response, action: (actor: Actor) => Promise<Response>) {
        const tenantId = req.tenantId;
        if (!tenantId || !req.user) {
            return res.status(400).json({ error: 'X-Tenant-ID header is required' });
        }
        try {
            return await action({ tenantId, userId: req.user.id, role: req.user.role });
        } catch (error) {
            if (error instanceof MatchError) {
                return res.status(error.status).json({ error: error.message });
            }
            this.logger.error('Error en la gestión de partidos', { error: (error as Error).message, tenantId });
            return res.status(500).json({ error: 'Error interno del servidor' });
        }
    }
}
