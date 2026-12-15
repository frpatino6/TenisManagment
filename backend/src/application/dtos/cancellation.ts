import { z } from 'zod';
import {
  MAX_CANCELLATION_WINDOW_HOURS,
  MIN_CANCELLATION_WINDOW_HOURS,
} from '../../domain/services/CancellationPolicy';

const OBJECT_ID_PATTERN = /^[a-fA-F0-9]{24}$/;

export const BookingIdParamsSchema = z.object({
  id: z.string().regex(OBJECT_ID_PATTERN, 'Id de reserva inválido'),
});

export const AdminCancelBookingBodySchema = z
  .object({
    reason: z.string().trim().max(500, 'El motivo no puede superar 500 caracteres').optional(),
  })
  .passthrough();

export const CancellationPolicySchema = z.object({
  windowHours: z
    .number({ invalid_type_error: 'Las horas de cancelación deben ser un número' })
    .int('Las horas de cancelación deben ser un número entero')
    .min(MIN_CANCELLATION_WINDOW_HOURS, `El mínimo es ${MIN_CANCELLATION_WINDOW_HOURS} horas`)
    .max(MAX_CANCELLATION_WINDOW_HOURS, `El máximo es ${MAX_CANCELLATION_WINDOW_HOURS} horas`),
});

export type AdminCancelBookingBodyDto = z.infer<typeof AdminCancelBookingBodySchema>;
export type CancellationPolicyDto = z.infer<typeof CancellationPolicySchema>;
