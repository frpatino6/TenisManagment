# 004 Cancelación y reembolsos (versión mínima)

Status: Approved
Ola: 2 (Fase A del handoff CEO). Esfuerzo: L (recortado a M/L).

## Problema
- El estudiante no puede cancelar: `mobile/lib/features/student/presentation/screens/my_bookings_screen.dart:762` muestra "Funcionalidad de cancelación en desarrollo".
- Solo existe cancelación por admin (`TenantAdminController.ts:1996`, `PATCH /api/tenant/bookings/:id/cancel`): cambia estado y libera horario, no devuelve dinero.
- Cancelación del profesor (`ProfessorDashboardController.ts:613` y ~1427): crea un `Payment` de multa con `status: 'paid'`, `method: 'cash'` sin cobrar, y sin `tenantId` (campo requerido en `PaymentModel.ts`). Además `cancelClass` (línea 613) es un TODO.
- No hay validación común de transiciones de estado (se puede cancelar/completar/cobrar dos veces según la ruta).
- Un horario liberado puede reservarse de nuevo y quedar con varias reservas; varias búsquedas `BookingModel.findOne({ scheduleId })` en `ProfessorDashboardController.ts` pueden devolver la reserva cancelada antigua.

## Reglas de negocio (aprobadas por el dueño)
1. Cada club tiene un plazo de cancelación en horas: por defecto 24, entero, mínimo 2, máximo 72.
2. El estudiante cancela con `horas restantes >= plazo`: se devuelve todo lo pagado al saldo del club, incluidos pagos en efectivo, transferencia o tarjeta. Nunca a la tarjeta.
3. El estudiante cancela con menos horas restantes: la reserva se cancela sin devolución, y la app lo dice antes de confirmar.
4. El profesor o el admin cancela: siempre devolución completa. No existe la opción de retenerla.
5. Sin multas en esta versión: ni por el profesor ni por no presentarse.
6. El estudiante no puede cancelar una reserva que ya empezó (409). El profesor y el admin sí, mientras no esté completada.
7. Reserva sin pago registrado: cancelar elimina la deuda y la devolución es 0, incluso fuera del plazo.
8. Una reserva cancelada o completada no se puede cancelar (409).

## Objetivos
- Estudiante cancela desde la app con la regla del plazo y ve antes el aviso de política.
- Admin y profesor cancelan con devolución correcta.
- Una sola regla de estados para cancelar.
- Corregir la búsqueda de la reserva vigente de un horario reutilizado.

## No objetivos
- Devolución a tarjeta o Wompi. Multas (profesor o no presentación). Reprogramar. Notificaciones por correo. Reservas recurrentes. Refactors no relacionados.

## Criterios de aceptación
- WHEN un estudiante cancela una reserva propia pendiente o confirmada y `horas restantes >= plazo`, THE SYSTEM SHALL cancelar, liberar el horario y devolver al saldo del club todo lo pagado.
- WHEN `horas restantes < plazo`, THE SYSTEM SHALL cancelar sin devolver y haberlo mostrado al estudiante antes de confirmar.
- WHEN el estudiante cancela una reserva sin pagos registrados, THE SYSTEM SHALL cancelar, eliminar la deuda y devolver 0, también fuera del plazo.
- WHEN profesor o admin cancela una reserva no completada, THE SYSTEM SHALL devolver todo lo pagado al saldo, sin multa.
- WHEN el estudiante intenta cancelar una reserva que ya empezó, THE SYSTEM SHALL responder 409.
- WHEN se cancela una reserva ya cancelada o completada, THE SYSTEM SHALL responder 409 sin cambios de dinero.
- WHEN dos cancelaciones llegan a la vez para la misma reserva, THE SYSTEM SHALL devolver el dinero una sola vez.
- WHEN una cancelación se interrumpe tras marcar la reserva con `refundStatus: 'pending'`, THE SYSTEM SHALL completar el reembolso al repetir la cancelación y responder éxito.
- WHEN un estudiante intenta cancelar la reserva de otro estudiante, THE SYSTEM SHALL responder 403; si es de otro club, 404.
- WHEN el admin cambia el plazo (entero de 2 a 72), THE SYSTEM SHALL aplicarlo solo a cancelaciones futuras; fuera de rango, 400.
- WHEN un horario liberado se reserva de nuevo, THE SYSTEM SHALL completar o cancelar la reserva vigente (`pending` o `confirmed`) y no la cancelada anterior.
