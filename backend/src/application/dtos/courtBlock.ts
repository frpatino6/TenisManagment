import { z } from 'zod';

const OBJECT_ID_PATTERN = /^[a-fA-F0-9]{24}$/;

export const CourtIdParamsSchema = z.object({
  id: z.string().regex(OBJECT_ID_PATTERN, 'Id de cancha inválido'),
});

export const CourtBlockParamsSchema = CourtIdParamsSchema.extend({
  blockId: z.string().regex(OBJECT_ID_PATTERN, 'Id de bloqueo inválido'),
});

export const CreateCourtBlockBodySchema = z
  .object({
    startTime: z.coerce.date({ invalid_type_error: 'startTime inválido' }),
    endTime: z.coerce.date({ invalid_type_error: 'endTime inválido' }),
    reason: z.string().trim().max(500, 'El motivo no puede superar 500 caracteres').optional(),
  })
  .refine(body => body.endTime > body.startTime, {
    message: 'endTime debe ser posterior a startTime',
    path: ['endTime'],
  });

export const ListCourtBlocksQuerySchema = z.object({
  from: z.coerce.date({ invalid_type_error: 'from inválido' }).optional(),
  to: z.coerce.date({ invalid_type_error: 'to inválido' }).optional(),
});

export type CreateCourtBlockBodyDto = z.infer<typeof CreateCourtBlockBodySchema>;

export const CourtCalendarQuerySchema = z.object({
  date: z
    .string({ required_error: 'date es requerido' })
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'date debe tener formato YYYY-MM-DD')
    .refine(value => {
      const parsed = new Date(`${value}T00:00:00.000Z`);
      return !Number.isNaN(parsed.getTime()) && parsed.toISOString().startsWith(value);
    }, 'date inválido'),
});
