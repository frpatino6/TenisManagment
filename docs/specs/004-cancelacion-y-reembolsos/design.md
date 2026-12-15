# Diseño 004

Status: Approved

## Estado actual (verificado)
- Saldo = valor calculado desde Payments y Bookings (`BalanceService.ts`) más un campo cacheado `StudentTenant.balance` (`BalanceService.syncBalance`, `getBulkBalances`). Un Payment sin `bookingId` se cuenta como recarga. Reservas `cancelled` se excluyen del cálculo, pero un Payment `wallet` ligado a la reserva no se anula.
- `PaymentModel.status`: pending|paid|cancelled; método cash|card|transfer|wallet.
- Config por club en `TenantModel.config`; no hay sección de cancelación.
- Estados de reserva: pending|confirmed|cancelled|completed.
- El repo no usa transacciones de Mongo y los tests corren sin replica set.

## Decisión
Un caso de uso único `CancelBookingUseCase` (actor: student|professor|admin) es el único lugar donde se cancelan reservas; los controladores solo hacen HTTP. Repositorios definidos como interfaces; errores propios que mapean a 403, 404 y 409.

Regla pura `evaluateCancellation({ status, startsAt, now, windowHours, actor, paidAmount })` -> `{ allowed, reason?, refundAmount, withinWindow }`, sin acceso a base de datos. `withinWindow` es verdadero cuando `horas restantes >= plazo`.
- `startsAt`: `schedule.startTime` en clases y `booking.bookingDate` en alquiler de cancha (no `schedule.date`).
- `paidAmount`: suma de los Payments `paid` con ese `bookingId` (no `booking.price`).

Orden del caso de uso:
1. Buscar la reserva por id y `tenantId`; verificar que pertenece al actor.
2. Calcular el reembolso con la regla pura.
3. Transición atómica `findOneAndUpdate` filtrando `status: { $in: ['pending','confirmed'] }`; en la misma operación guardar `status: 'cancelled'`, datos de cancelación, `refundedAmount` y `refundStatus` (`pending` si hay algo que devolver, si no `none`).
4. Si no modificó nada: 409. Excepción: si la reserva está cancelada con `refundStatus: 'pending'`, completar los pasos 5 a 8 y responder éxito (recuperación de fallo parcial).
5. Dinero, con operaciones repetibles sin duplicar:
   - Payments `pending` de la reserva: siempre a `cancelled`.
   - Con devolución, Payment `wallet` pagado: a `cancelled`.
   - Con devolución, Payment `cash|card|transfer` pagado: `$unset` de `bookingId` y `professorId` y `$set` de `refundedBookingId`. `BalanceService` ya cuenta un pago sin `bookingId` como recarga, así que el saldo sube sin crear otro Payment ni duplicar ingresos.
   - Sin devolución: no tocar los pagos `paid`.
6. Liberar el horario solo si `schedule.studentId` sigue siendo el estudiante de esta reserva: `isAvailable: true`, quitar `studentId`, `status: 'cancelled'`.
7. `BalanceService.syncBalance(studentId, tenantId)`. Sin `$inc`.
8. Poner `refundStatus` en `done` si estaba `pending` y registrar un log.

Sin transacciones de Mongo.

## Datos (opcionales, sin migración)
- `TenantModel.config.cancellationPolicy?: { windowHours: number }`; el valor por defecto (24) se aplica al leer.
- `BookingModel`: `cancelledBy` (student|professor|admin), `cancelledAt`, `cancellationReason`, `refundedAmount`, `refundStatus` (none|pending|done). También `domain/entities/Booking.ts`.
- `PaymentModel`: `refundedBookingId?` (ObjectId de la reserva devuelta).

## API
Formato `{ success, data, message }`, validación Zod y DTOs en `application/dtos/`. Monto y tenant nunca salen del body.
- `GET /api/student-dashboard/bookings/:id/cancellation-preview` -> `{ allowed, reason?, withinWindow, windowHours, paidAmount, refundAmount }`.
- `POST /api/student-dashboard/bookings/:id/cancel` -> `{ bookingId, status, refundedAmount, withinWindow }`.
- Ambas: rol `student`, `requireClubMember` y club activo; 400 si falta `X-Tenant-ID`. Reserva de otro estudiante 403; de otro club 404.
- `PATCH /api/tenant/bookings/:id/cancel`: body `{ reason? }`, usa el caso de uso.
- `PUT /api/professor-dashboard/schedules/:scheduleId/cancel-booking`: usa el caso de uso y conserva `findOwnedSchedule`. Ignora `penaltyAmount` sin error (apps antiguas lo envían) y se elimina la creación de multa.
- `PUT /api/professor-dashboard/schedule/:classId/cancel`: el parámetro pasa a `:scheduleId`, apunta al mismo handler y se elimina `cancelClass` del controlador.
- `PUT /api/tenant/me`: valida `config.cancellationPolicy` (entero 2 a 72, si no 400) sin cambiar el manejo del resto de `config`.
- Códigos: 400 validación, 403 no es dueño, 404, 409 estado inválido o ya empezada (estudiante).

## Corrección de reservas múltiples por horario
Cuatro `BookingModel.findOne({ scheduleId })` de `ProfessorDashboardController.ts` (~243, ~398, ~1361, ~1471) deben elegir la reserva vigente: cancelar y completar clase solo `pending`/`confirmed`; vistas de horario excluyen `cancelled`. En `completeClass`, sin reserva vigente: 409 antes de modificar el horario.

## Seguridad
- Dueño de la reserva y tenant verificados en el caso de uso. El monto sale del servidor. Idempotencia contra doble toque y recuperación de fallo parcial. Auditoría: log y campos `cancelledBy/At`.

## Flutter
- `my_bookings_screen.dart`: diálogo con vista previa y tres mensajes (con devolución, fuera del plazo con pago, sin pagos), válido también para alquiler de cancha; botón deshabilitado al enviar, estados de carga y error con `friendly_error_message.dart`; se quita "Para cancelar, contacta al club".
- `StudentRepository` con preview y cancelación; tras cancelar se invalidan `studentBookingsProvider`, `upcomingBookingsProvider`, `bookingHistoryProvider` y `studentInfoProvider`.
- Profesor: `schedule_widget.dart` sin campo ni textos de multa; se elimina `penaltyAmount` de provider, repositorio, servicio y tests.
- Configuración del club: campo "Horas para cancelar con devolución" (2 a 72, muestra 24 si no hay valor).
- Cancelación por admin: el diálogo indica que lo pagado vuelve al saldo del estudiante.

## Pruebas
- Unit: `evaluateCancellation` (borde exacto, un minuto menos, cada actor, ya empezada, completada, sin pagos); caso de uso con mocks (otro estudiante, otro club, ya cancelada, recuperación `pending`, horario tomado por otro).
- `MongoMemoryServer` dentro de `npm test` (no en `integration/`): doble cancelación simultánea devuelve una vez; saldo final con wallet, efectivo, tarjeta y sin pago, dentro y fuera del plazo; `calculateBalance`, `getBulkBalances` y `StudentTenant.balance` coinciden.
- Rutas: 400, 403, 404, 409; `penaltyAmount` no crea Payment. Horario cancelado y reservado de nuevo: completar o cancelar afecta la reserva nueva.
- Flutter: los tres mensajes del diálogo, error, doble toque y validación del plazo.

## Riesgos
- Dos fuentes de saldo (calculado y cacheado): mitigado con `syncBalance` y test de consistencia.
- Fallo parcial entre la transición y el dinero: recuperable repitiendo la cancelación (`refundStatus: 'pending'`).
