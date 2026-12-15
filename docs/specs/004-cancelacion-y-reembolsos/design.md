# Diseño 004

Status: Draft

## Estado actual (verificado)
- Saldo = valor calculado desde Payments y Bookings (`BalanceService.ts` cabecera) más un campo cacheado `StudentTenant.balance` actualizado con `$inc` (`BalanceService.ts:236-243`, `BookingService.ts:408`, `MongoRepositories.ts:205`). Reservas `cancelled` se excluyen del cálculo, pero un Payment `wallet` ligado a la reserva no se anula.
- `PaymentModel.status`: pending|paid|cancelled; método cash|card|transfer|wallet.
- Config por club en `TenantModel.config` (`TenantModel.ts:6`); no hay sección de cancelación.
- Estados de reserva: pending|confirmed|cancelled|completed (`BookingModel.ts:12`).

## Decisión
Un caso de uso único `CancelBookingUseCase` (actor: student|professor|admin) usado por las 3 rutas actuales; los controladores solo hacen HTTP. Reglas de dominio puras en una función `evaluateCancellation(booking, now, policy, actor)` -> `{allowed, refundAmount, reason}`.

Reembolso: anular (`status: 'cancelled'`) el Payment `wallet` de la reserva y recalcular/ajustar el saldo con una única vía (reutilizar `BalanceService`, no `$inc` suelto). Debe ser idempotente: transición atómica `findOneAndUpdate({status: {$in:[pending,confirmed]}}, {status:'cancelled'})`; si no modifica, 409. Sin transacciones multi-documento si no hay replica set (por verificar en Render/Atlas); si no hay, ordenar: marcar cancelada -> reembolsar con clave idempotente.

## Datos (db-schema-designer)
- `TenantConfig.cancellationPolicy?: { windowHours: number (default 24, min 0, max 168) }`.
- `Booking`: `cancelledBy` (student|professor|admin), `cancelledAt`, `refundedAmount`.
- Multa: `Payment` con `status: 'pending'`, `concept: 'no_show_fine'`, siempre con `tenantId`.
Sin migración: campos opcionales, valor por defecto en lectura.

## API (api-contract-writer)
- `POST /api/student/bookings/:id/cancel` (nuevo, auth estudiante, tenant header). Respuesta `{success, data:{refundedAmount, policyApplied}}`.
- `GET /api/student/bookings/:id/cancellation-preview` para mostrar el aviso antes de confirmar.
- `PATCH /api/tenant/bookings/:id/cancel` ahora acepta `{reason, refund?: boolean}` (por defecto devuelve).
- Profesor: unificar `cancelClass` (TODO) y la ruta de schedule en el mismo caso de uso; quitar el Payment de multa pagado.
- `PUT /api/tenant/config` acepta `cancellationPolicy`.
- Códigos: 400 validación, 403 no es dueño, 404, 409 estado inválido.

## Seguridad
- Dueño de la reserva y tenant verificados en el caso de uso, no en el cliente. El monto de devolución sale del servidor, nunca del body. Idempotencia contra doble toque. Auditoría: log + campos `cancelledBy/At`.

## Flutter
- Reemplazar el snackbar de `my_bookings_screen.dart:762` por diálogo con vista previa de política y confirmar. Ajuste del plazo en configuración del club (admin). Refrescar saldo tras cancelar.

## Pruebas
- Unit: `evaluateCancellation` (borde exacto del plazo, actores), caso de uso con repos mock (doble cancelación, estado completado, otro tenant). Integración con mongodb-memory-server para la idempotencia. Flutter: diálogo y estados.

## Riesgos
- Ruptura del saldo calculado vs cacheado (dos fuentes). Mitigar con test de consistencia. Reservas antiguas pagadas sin Payment wallet (por verificar): el reembolso debe basarse en `booking.price` pagado, no suponer Payment.
