import { z } from 'zod';

const GroupStageConfigSchema = z.object({
    numberOfGroups: z.number().int().positive(),
    advancePerGroup: z.number().int().positive(),
    pointsForWin: z.number().int().nonnegative(),
    pointsForDraw: z.number().int().nonnegative(),
    pointsForLoss: z.number().int().nonnegative(),
    seedingMethod: z.enum(['RANKING', 'RANDOM']),
});

const CategorySchema = z.object({
    name: z.string().min(1, 'El nombre de la categoría es requerido'),
    gender: z.enum(['MALE', 'FEMALE', 'MIXED']),
    format: z.enum(['SINGLE_ELIMINATION', 'HYBRID']).optional(),
    groupStageConfig: GroupStageConfigSchema.optional(),
    minElo: z.number().int().nonnegative().optional(),
    maxElo: z.number().int().nonnegative().optional(),
});

export const TournamentCreateSchema = z.object({
    name: z.string().min(1, 'El nombre del torneo es requerido'),
    description: z.string().nullish().transform((value) => value ?? ''),
    startDate: z.coerce.date(),
    endDate: z.coerce.date(),
    categories: z.array(CategorySchema).min(1, 'Debe haber al menos una categoría'),
});
export const TournamentUpdateSchema = z.object({
    name: z.string().min(1, 'El nombre del torneo es requerido').optional(),
    description: z.string().optional(),
    startDate: z.coerce.date().optional(),
    endDate: z.coerce.date().optional(),
    categories: z.array(CategorySchema.partial().extend({
        id:z.string().optional(),
    })).optional(), 
});

export type TournamentCreateDto = z.infer<typeof TournamentCreateSchema>;
