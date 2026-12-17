import { z } from 'zod';

const objectId = z.string().regex(/^[a-f\d]{24}$/i, 'Identificador inválido');
const collectionMethod = z.enum(['cash', 'transfer'], { message: 'Método de cobro inválido (cash, transfer)' });
const note = z.string().trim().max(500).optional();

export const ResourceIdParamsSchema = z.object({ id: objectId });

export const BalanceMovementsQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

export const UpdateStudentBalanceBodySchema = z
  .object({
    amount: z.number({ message: 'Monto válido requerido' }).finite(),
    type: z.enum(['add', 'subtract', 'set'], { message: 'Tipo de operación inválido (add, subtract, set)' }),
    reason: z.string({ message: 'El motivo es obligatorio' }).trim().min(3, 'El motivo es obligatorio').max(200),
  })
  .refine((body) => (body.type === 'set' ? body.amount >= 0 : body.amount !== 0), {
    message: 'Monto válido requerido',
    path: ['amount'],
  });

export const ConfirmPaymentBodySchema = z.object({ method: collectionMethod, note });

export const ConfirmBookingBodySchema = z
  .object({
    paymentStatus: z.enum(['paid', 'pending']).default('paid'),
    method: collectionMethod.optional(),
    note,
  })
  .refine((body) => body.paymentStatus !== 'paid' || body.method !== undefined, {
    message: 'El método de cobro es obligatorio',
    path: ['method'],
  });
