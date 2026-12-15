# 004 Cancelación y reembolsos (versión mínima)

Status: Draft
Ola: 2 (Fase A del handoff CEO). Esfuerzo: L (recortado a M/L).

## Problema
- El estudiante no puede cancelar: `mobile/lib/features/student/presentation/screens/my_bookings_screen.dart:762` muestra "Funcionalidad de cancelación en desarrollo".
- Solo existe cancelación por admin (`TenantAdminController.ts:1996`, `PATCH /api/tenant/bookings/:id/cancel`): cambia estado y libera horario, no devuelve dinero.
- Cancelación del profesor (`ProfessorDashboardController.ts:613` y ~1427): crea un `Payment` de multa con `status: 'paid'`, `method: 'cash'` sin cobrar, y sin `tenantId` (campo requerido en `PaymentModel.ts`). Además `cancelClass` (línea 613) es un TODO.
- No hay validación común de transiciones de estado (se puede cancelar/completar/cobrar dos veces según la ruta).

## Propuesta (pendiente de confirmar por el dueño)
- Plazo configurable por club, en horas, por defecto 24. **Propuesta.**
- Cancela el estudiante dentro del plazo: devolución completa al saldo del club (no a tarjeta). Fuera del plazo: sin devolución. **Propuesta.**
- Cancela profesor o club: siempre devolución completa, sin multa al estudiante. **Propuesta.**
- Multa solo por no presentarse, como deuda pendiente, nunca cobrada automáticamente. **Propuesta.**

## Objetivos
- Estudiante cancela desde la app con la regla del plazo y ve antes el aviso de política.
- Admin y profesor cancelan con devolución correcta.
- Una sola regla de estados para cancelar.

## No objetivos
- Devolución a tarjeta/Wompi. Política distinta por servicio. Reprogramar. Multas automáticas. Reservas recurrentes.

## Criterios de aceptación
- WHEN un estudiante cancela una reserva propia pendiente o confirmada y faltan más horas que el plazo del club, THE SYSTEM SHALL cancelar, liberar el horario y devolver al saldo el monto pagado.
- WHEN faltan menos horas que el plazo, THE SYSTEM SHALL cancelar y no devolver, y haberlo mostrado al estudiante antes de confirmar.
- WHEN profesor o admin cancela una reserva pagada, THE SYSTEM SHALL devolver el monto completo al saldo sin multa.
- WHEN se cancela una reserva ya cancelada o completada, THE SYSTEM SHALL rechazar con 409 y sin cambios de dinero.
- WHEN dos cancelaciones llegan a la vez para la misma reserva, THE SYSTEM SHALL devolver el dinero una sola vez.
- WHEN un admin marca no presentado con multa, THE SYSTEM SHALL registrar una deuda pendiente y no un cobro pagado.
- WHEN un estudiante intenta cancelar la reserva de otro o de otro club, THE SYSTEM SHALL responder 403/404.
- WHEN el admin cambia el plazo, THE SYSTEM SHALL aplicarlo solo a cancelaciones futuras.

## Preguntas abiertas (dueño)
1. ¿Plazo por defecto 24 h y configurable por club? ¿Mínimo/máximo permitido?
2. ¿Devolución al saldo del club (no a tarjeta) aprobada? ¿Se comunica así al club por escrito?
3. ¿La multa por no presentarse entra en esta versión o queda para después del piloto?
4. ¿Cancelar clases ya pagadas con efectivo/transferencia (sin saldo) devuelve a saldo igual?
