# Tareas 004

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/004-cancelacion-y-reembolsos`; nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Approved. Rama: `feature/004-cancelacion-y-reembolsos`. Orden estricto; una tarea por agente.

1. Datos: `cancellationPolicy?` en `TenantModel.config`; `cancelledBy/cancelledAt/cancellationReason/refundedAmount/refundStatus` en `BookingModel` y `domain/entities/Booking.ts`; `refundedBookingId?` en `PaymentModel`. Done: tsc ok, campos opcionales, sin migración.
2. Backend: `evaluateCancellation` + `CancelBookingUseCase` (repositorios como interfaces, errores 403/404/409, atómico, recuperable con `refundStatus: 'pending'`, saldo vía `BalanceService.syncBalance`) + tests unit y con `MongoMemoryServer`. Files: `application/use-cases/`, `domain/`, `application/dtos/`. Done: tests de borde, doble cancelación y saldo pasan.
3. Backend: rutas. Estudiante (`cancellation-preview`, `cancel`), admin (`PATCH /api/tenant/bookings/:id/cancel`), profesor (`cancel-booking` y `/schedule/:scheduleId/cancel`, sin multa, `penaltyAmount` ignorado, eliminar `cancelClass`), `PUT /api/tenant/me` con `cancellationPolicy`, y corrección de los 4 `findOne({ scheduleId })` (`completeClass` responde 409 sin reserva vigente). Done: tsc, lint y tests de rutas pasan.
4. Flutter: diálogo de cancelación del estudiante con vista previa, repositorio e invalidaciones; quitar multa del profesor; campo de plazo en configuración del club; aviso en cancelación por admin. Done: analyze y format limpios.
5. Flutter: tests del diálogo (tres mensajes, error, doble toque) y validación del plazo. Done: tests nuevos pasan.
6. Cierre: `npx tsc --noEmit`, `npm run lint`, `npm test`, `flutter analyze`, `flutter test`; versión backend 3.4.0 en commit aparte; PR contra `main` (sin merge ni deploy; no marcar Done).
