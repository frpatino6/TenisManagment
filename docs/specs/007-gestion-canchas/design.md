# 007 Diseño

Status: Draft

## Estado actual (verificado)
- `CourtModel` (`infrastructure/database/models/CourtModel.ts`): name, type, price, isActive. Sin bloqueos.
- CRUD canchas en `TenantAdminController.ts` (list 968, create 1003, update 1053, delete 1090); rutas en `presentation/routes/tenant.ts:42-45`. Lógica dentro del controlador (no hay casos de uso de canchas en `application/use-cases`).
- `BookingModel` tiene `courtId`, `bookingDate`, `endTime` e índices no únicos.
- Alquiler de cancha en `application/services/BookingService.ts:308`.

## Capas
- Dominio/infra: nueva colección `CourtBlock` (tenantId, courtId, startAt, endAt, reason, createdBy). Índice `{tenantId, courtId, startAt, endAt}`.
- Aplicación: casos de uso `DeleteCourt` (con chequeo de reservas futuras), `CreateCourtBlock`, `DeleteCourtBlock`, `ListCourtBlocks`, `CreateBookingAsAdmin`. Mover la lógica fuera del controlador al tocar estos endpoints (principio hexagonal de AGENTS.md).
- `BookingService` consulta bloqueos al validar conflicto de cancha (también en la ruta del estudiante).
- Presentación: rutas bajo `/api/tenant` (rol administrador, `extractTenantId`).
- Mobile (`mobile/lib/features/tenant_admin`): botón desactivar/eliminar con mensaje, pantalla de bloqueos, flujo "reservar para estudiante". Calendario por columnas en Fase B.

## Contrato (propuesta, lo cierra api-contract-writer)
- `DELETE /api/tenant/courts/:id` agrega 409 con conteo de reservas futuras.
- `GET/POST /api/tenant/courts/:id/blocks`, `DELETE /api/tenant/courts/:id/blocks/:blockId`.
- `POST /api/tenant/bookings` (reserva por administrador) con `studentId`, `courtId`, fecha, duración, `paymentMode`.
- Formato de respuesta estándar de AGENTS.md.

## Seguridad
- Toda consulta filtra por `tenantId`; verificar que `courtId` y `studentId` pertenezcan al tenant (evitar IDOR).
- Solo rol administrador del tenant.
- Doble reserva (verificado, sin control hoy): el chequeo-luego-guardado de `BookingService.ts:40-130` + `create` (~395) no es atómico. Opciones: (a) índice único parcial por franja (tenantId, courtId, inicio) para reservas activas, capturando el error de duplicado como 409; (b) transacción Mongo (requiere replica set); (c) `findOneAndUpdate` condicional. Recomendado: (a) para canchas con franjas fijas y (c) `findOneAndUpdate({_id, isAvailable:true})` para `Schedule` (~340-362). Si las franjas pueden solaparse con duraciones libres, (a) no basta: usar documento de bloqueo por franja o transacción; lo decide el backend-implementer con aval del architect antes de codificar.

## Pruebas
- Unit: borrado con y sin reservas; bloqueo vs. reserva solapada; reserva admin con conflicto; concurrencia (dos intentos simultáneos con `Promise.all` sobre la misma cancha/franja: una reserva creada, la otra 409; igual para `Schedule`; usar `mongodb-memory-server` para que el índice/operación atómica se pruebe de verdad).
- Mobile: tests de provider y de diálogo de borrado.
