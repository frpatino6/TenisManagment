# Diseño 005

Status: Done

## Estado actual (verificado)
- `PaymentModel` (tenantId, studentId, professorId, bookingId, amount, status, method, description) es la única fuente de movimientos; no hay modelo de ledger.
- `TransactionModel` guarda solo intentos de pasarela (Wompi).
- Saldo: `BalanceService.calculateBalance` desde Payments/Bookings y `syncBalance` que actualiza el cacheado (`BalanceService.ts:236-243`).
- Admin: totales con `status:'paid'` y `method != wallet` (`TenantAdminController.ts:1196-1203`).

## Cifra única (hallazgo verificado)
Crear `MoneyReportService` (aplicación) con `getCollected`, `getReceivable` y `getStudentSpent` según la definición de requirements. Se reemplazan los cálculos de `TenantAdminController.ts:1189-1208, 1295-1315`, `ProfessorDashboardController.ts:499-560`, `AnalyticsController.ts:377-397, 440, 726, 837`, `SuperAdminController.ts:333-335`, `StudentDashboardController.ts:276-314, 348-361`. Sin cambios de esquema; verificar índice `{tenantId, status, createdAt}` en Payment.

## Opciones
1. Modelo nuevo `BalanceMovement` (ledger append-only), escrito por `BalanceService`. Recomendada.
2. Agregar campos de auditoría a Payment. Insuficiente: un ajuste manual no es un Payment.
3. Event sourcing completo. Excesivo.

## Decisión
Opción 1, mínima: el movimiento es registro de auditoría; la verdad del saldo sigue siendo `calculateBalance`, con un único cambio: suma los movimientos `adjustment`. No se usan `Payment` para ajustes (ensuciarían "cobrado"). Todo cambio de saldo pasa por un método de `BalanceService` que escribe el movimiento.

Apertura: tipo `opening`, informativa, no entra en `calculateBalance` (las recargas y usos anteriores ya están contados). Antes de crearla, un informe sin escritura lista los alumnos cuyo saldo guardado no coincide con el calculado (ajustes manuales perdidos o pendientes de perderse); el dueño decide qué valor queda y la diferencia aceptada se guarda como `adjustment`.

Devolución (004): el movimiento `refund` se escribe desde `CancelBookingUseCase` a través de su puerto de saldo (`MongoCancellationRepositories.ts`), una sola vez aunque se reintente.

## Datos (db-schema-designer)
`BalanceMovement`: tenantId, studentId, type (opening|topup|booking_charge|refund|adjustment|manual_collection), amount (con signo), balanceBefore, balanceAfter, reason, method?, note?, bookingId?, paymentId?, createdBy (authUserId; vacío en apertura), createdAt. Índices `{tenantId, studentId, createdAt:-1}` y `{tenantId, createdAt:-1}`. Append-only: sin update ni delete en el repositorio.
Payment: añadir `collectedBy?`, `note?`. Opcionales, sin migración.

## API (api-contract-writer)
- `GET /api/tenant/students/:id/balance-movements?page&limit` (admin).
- `GET /api/student-dashboard/balance-movements` (propio, tenant header; no devuelve `createdBy`).
- `PATCH /api/tenant/students/:id/balance` pasa a exigir `{amount, reason}`.
- Cobro manual: `{method: 'cash'|'transfer', note?}`.
- `GET` ganancias profesor: `{collected, pending}` por semana/mes/total (mantener nombres actuales de campos para no romper la app; añadir `pending*`).
- Respuesta estándar `{success,data}`.

## Seguridad
- Solo admin del club escribe; el motivo es obligatorio y se valida con Zod; no se acepta `createdBy` del cliente. El estudiante solo lee lo suyo. Sin PII extra en logs.

## Flutter
- Pantalla de historial de saldo (admin por estudiante; estudiante propio), campo método/nota en el cobro manual, tarjetas del profesor con "cobrado" y "por cobrar".

## Tests
- Unit: `MoneyReportService` devuelve `studentCredit` (saldo a favor de alumnos) aparte y una devolución a saldo no cambia `collected`; `MoneyReportService` con fixtures de pagos en cada estado y método (paid/pending/cancelled x wallet/cash/card) y prueba de paridad entre admin, profesor, analítica, super admin y alumno para los mismos datos; `BalanceService` escribe movimiento por tipo y mantiene before/after coherente; consulta de ganancias filtra por estado; validación Zod. Integración: ajuste concurrente. Flutter: listas y formulario.

## Dependencias
- 004 ya está en `main`; 005 añade el movimiento `refund` en `CancelBookingUseCase`.
