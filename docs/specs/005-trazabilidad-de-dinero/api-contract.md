# API Contract: 005 Trazabilidad de dinero

Status: Draft (pendiente de revisión del dueño y de `architect`)
Fuente: `requirements.md` (Approved), `design.md` (API y Seguridad), tasks.md paso 2.

## Overview

Cambios de contrato sobre 4 endpoints existentes y 2 nuevos:

| Método | Ruta | Estado |
|---|---|---|
| PATCH | `/api/tenant/students/:id/balance` | Modifica body (exige `reason`) |
| GET | `/api/tenant/students/:id/balance-movements` | Nuevo (admin) |
| PATCH | `/api/tenant/payments/:id/confirm` | Modifica body (exige `method`) |
| PATCH | `/api/tenant/bookings/:id/confirm` | Modifica body (exige `method` si `paid`) |
| GET | `/api/professor-dashboard/earnings` | Añade campos `pending*` |
| GET | `/api/student-dashboard/balance-movements` | Nuevo (alumno) |

Convenciones:
- Éxito: `{ "success": true, "data": {...}, "message": "..." }`. Error: `{ "success": false, "message": "...", "errors?": [] }`.
- Fechas ISO 8601. IDs como string. Nunca exponer `__v`, hashes, tokens ni `authUserId` crudo.
- Paginación (lista): `data: { page, limit, total, items[] }`.
- Todos los endpoints: `Authorization: Bearer <token>`. Rutas `/tenant/*` pasan por `firebaseAuthMiddleware`, `requireRole('tenant_admin')`, `extractTenantId` y `requireTenantAccess` (`presentation/routes/tenant.ts:20-28`).

**Discrepancias detectadas con el código actual (hay que resolverlas en el mismo despliegue que la app):**
- Los controladores actuales NO usan el formato `{success,data}`: `updateStudentBalance` responde `{studentId,newBalance,message}` y errores `{error}`; `getEarningsStats` responde los campos sin envolver y errores `{error}`. Flutter lee `data['newBalance']` en la raíz (`tenant_admin_repository_impl.dart:1407`).
- `updateStudentBalance` hoy acepta `type` opcional-en-la-práctica (400 si no es add/subtract/set) y NO valida `reason` (ni siquiera lo exige).
- `confirmManualPayment` no tiene body. Flutter lo llama en `tenant_admin_repository_impl.dart:1446`; pasar a exigir `method` rompe esa llamada hasta que la app se actualice.
- `confirmBooking` lee `paymentStatus` sin validar (default `'paid'`). Flutter lo envía desde `tenant_booking_details_screen.dart:868` y `tenant_booking_actions.dart:82`.

---

## Data Models

### BalanceMovement (append-only, sin update ni delete)
```
{
  id: string,
  studentId: string,
  type: 'opening' | 'topup' | 'booking_charge' | 'refund' | 'adjustment' | 'manual_collection',
  amount: number,            // con signo; apertura = saldo en ese momento
  balanceBefore: number,
  balanceAfter: number,
  reason?: string,           // obligatorio en adjustment
  method?: 'cash' | 'transfer',
  note?: string,
  bookingId?: string,
  paymentId?: string,
  createdByName?: string,    // solo en vista admin; null en apertura
  createdAt: string          // ISO 8601
}
```
Campos internos (`tenantId`, `createdBy` = authUserId) no se exponen.

### Payment (campos nuevos, opcionales, sin migración)
- `collectedBy?` (authUserId, interno, no se expone)
- `note?`
- `method` ya existe; para cobro manual pasa a ser `cash | transfer`.

---

## Endpoints

### PATCH /api/tenant/students/:id/balance

**Description:** Ajusta el saldo de un alumno y registra un movimiento `adjustment` con motivo.
**Auth:** Required — roles: `tenant_admin`
**Scope:** El alumno `:id` debe tener `StudentTenant` en el tenant del header/token. Si no, 404.

**Request body (Zod shape):**
```
z.object({
  amount: z.number().finite(),                       // distinto de 0 para add/subtract; >= 0 para set
  type: z.enum(['add', 'subtract', 'set']),          // se mantiene (lo envía la app)
  reason: z.string().trim().min(3).max(200)          // obligatorio (antes opcional/ignorado)
})
```

**Response 200:**
```
{ "success": true, "data": { "studentId": "...", "newBalance": 0, "movement": { BalanceMovement } }, "message": "Balance actualizado exitosamente" }
```
Compatibilidad: mientras la app no migre, el backend debe seguir devolviendo `newBalance` en la raíz. Decidir (ver Flutter Integration Notes).

**Errors:**
- 400 validation failed (amount no finito, type inválido, `reason` ausente o < 3 caracteres, `amount` 0 en add/subtract)
- 401 unauthenticated
- 403 rol distinto de tenant_admin o tenant no accesible
- 404 alumno no existe en este club
- 500 error interno

**Notes:** `add` suma, `subtract` resta, `set` fija; el movimiento guarda `amount` = delta real, `balanceBefore`, `balanceAfter`. El saldo puede quedar negativo (decisión 1). Se escribe por `BalanceService`, nunca directo en `StudentTenant`.

---

### GET /api/tenant/students/:id/balance-movements

**Description:** Historial de movimientos de saldo de un alumno del club.
**Auth:** Required — roles: `tenant_admin`
**Scope:** Solo movimientos con `tenantId` del token y `studentId = :id`. Otro club o alumno ajeno: 404.

**Query (Zod shape):**
```
z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20)
})
```

**Response 200:**
```
{
  "success": true,
  "data": {
    "page": 1, "limit": 20, "total": 0,
    "items": [ { BalanceMovement } ]   // más recientes primero; incluye createdByName
  }
}
```

**Errors:**
- 400 query inválida
- 401 unauthenticated
- 403 rol distinto de tenant_admin
- 404 alumno no existe en este club
- 500 error interno

**Notes:** Historial desde el despliegue; no se inventan movimientos antiguos. La apertura aparece como `type: 'opening'` con `createdByName: null`.

---

### PATCH /api/tenant/payments/:id/confirm

**Description:** Confirma un pago `pending` como cobrado, con método y nota.
**Auth:** Required — roles: `tenant_admin`
**Scope:** `Payment._id = :id` y `tenantId` del token; otro club: 404.

**Request body (Zod shape):**
```
z.object({
  method: z.enum(['cash', 'transfer']),              // obligatorio
  note: z.string().trim().max(500).optional()
})
```

**Response 200:**
```
{ "success": true, "data": { "id": "...", "status": "paid", "method": "cash", "note": null, "paidAt": "2026-12-17T10:00:00.000Z" }, "message": "Pago confirmado" }
```

**Errors:**
- 400 validation failed (`method` ausente o distinto de cash/transfer) o pago ya `paid` (hoy también 400, se mantiene)
- 401 unauthenticated
- 403 rol distinto de tenant_admin
- 404 pago no existe en este club
- 500 error interno

**Notes:** Guarda `collectedBy` (admin autenticado, nunca del body), `note`, `method` y registra `manual_collection` en `BalanceMovement`. La descripción fija "Confirmado por Admin en ..." deja de usarse para el método. `paid` con `method: wallet` no es cobro manual.

---

### PATCH /api/tenant/bookings/:id/confirm

**Description:** Confirma una reserva y, si se marca como pagada, registra el cobro manual.
**Auth:** Required — roles: `tenant_admin`
**Scope:** `Booking._id = :id` y `tenantId` del token; otro club: 404.

**Request body (Zod shape):**
```
z.object({
  paymentStatus: z.enum(['paid', 'pending']).default('paid'),
  method: z.enum(['cash', 'transfer']).optional(),   // obligatorio si paymentStatus = 'paid'
  note: z.string().trim().max(500).optional()
}).refine(d => d.paymentStatus !== 'paid' || d.method !== undefined, { message: 'method requerido para cobro' })
```

**Response 200:**
```
{ "success": true, "data": { "bookingId": "...", "status": "confirmed", "paymentStatus": "paid", "method": "cash", "note": null }, "message": "Reserva confirmada" }
```

**Errors:**
- 400 validation failed (paymentStatus inválido, `method` ausente con `paid`) o reserva `cancelled` (hoy 400, se mantiene)
- 401 unauthenticated
- 403 rol distinto de tenant_admin
- 404 reserva no existe en este club
- 500 error interno

**Notes:** Cobro con `paid` escribe `Payment` con `method`, `note`, `collectedBy` y un `manual_collection` en `BalanceMovement`. Con `paymentStatus: 'pending'` no se cobra (queda por cobrar). Riesgo: la app actual envía `paymentStatus: 'paid'` sin `method` en dos pantallas; hay que actualizarla antes de desplegar.

---

### GET /api/professor-dashboard/earnings

**Description:** Ganancias del profesor en el club activo: cobrado y por cobrar.
**Auth:** Required — roles: `professor` (middleware `requireClubMember`, `presentation/routes/professorDashboard.ts:32`)
**Scope:** Solo pagos con `professorId` del profesor autenticado y `tenantId` del header. Sin acceso a pagos de otros profesores.

**Query:** ninguna (periodos fijos: semana, mes, total).

**Response 200 (propuesta):**
```
{
  "success": true,
  "data": {
    "monthlyEarnings": 0,        // cobrado del mes (nombre actual, ahora solo paid y method != wallet)
    "weeklyEarnings": 0,         // cobrado de la semana
    "classesThisMonth": 0,
    "totalEarnings": 0,          // cobrado total
    "pendingMonthlyEarnings": 0, // por cobrar del mes (pending + devengado sin pago, sin duplicar)
    "pendingWeeklyEarnings": 0,
    "pendingTotalEarnings": 0
  }
}
```
Campos actuales conservados. Las clases devueltas a saldo no cuentan para el profesor.

**Errors:**
- 401 unauthenticated
- 403 no miembro del club
- 404 profesor no encontrado
- 500 error interno

**Notes:** Fecha de periodo = `paidAt`, o `createdAt` si no existe (documentado). Cálculo vía `MoneyReportService` (no en el controlador). `classesThisMonth` cuenta pagos del mes con `paid`.

---

### GET /api/student-dashboard/balance-movements

**Description:** Historial propio de movimientos de saldo del alumno en el club activo.
**Auth:** Required — roles: `student`
**Scope:** Solo `studentId` del token y `tenantId` del header. Otro alumno o club: 404.

**Query (Zod shape):** igual que el endpoint de admin (`page` default 1, `limit` default 20, max 100).

**Response 200:**
```
{
  "success": true,
  "data": {
    "page": 1, "limit": 20, "total": 0,
    "items": [ { BalanceMovement } ]   // SIN createdByName ni datos del admin
  }
}
```

**Errors:**
- 400 query inválida
- 401 unauthenticated
- 403 rol distinto de student
- 404 club no accesible
- 500 error interno

**Notes:** Muestra todos los tipos (recargas, usos, devoluciones, ajustes con motivo, apertura). `reason` sí se muestra al alumno; `note` interno del admin no se muestra (decidir, ver abajo).

---

## Business Rules

- Solo `tenant_admin` escribe movimientos. Ningún cliente envía `createdBy`/`collectedBy`; siempre sale del token.
- `reason` obligatorio en todo `adjustment`; validado con Zod, no solo en la app.
- `BalanceMovement` es append-only: sin PATCH ni DELETE.
- Todo cambio de saldo pasa por `BalanceService`, que escribe el movimiento y mantiene `balanceBefore`/`balanceAfter` coherentes.
- Cobro manual: método `cash | transfer` obligatorio; nota opcional.
- Movimiento `opening` es informativo y no entra en `calculateBalance`.
- Cifras de earnings: cobrado = `paid` y `method != wallet`; por cobrar = `pending`; `cancelled` no cuenta.

## Flutter Integration Notes

Decisiones que el dueño debe confirmar antes de implementar (cada una rompe o no la app):
1. **Formato de respuesta de `PATCH .../balance`:** ¿`{success,data}` con `newBalance` dentro de `data` (requiere cambiar `tenant_admin_repository_impl.dart:1407` en el mismo PR), o mantener `newBalance` en raíz durante la transición?
2. **`method` obligatorio en `PATCH /payments/:id/confirm` y en `PATCH /bookings/:id/confirm` (paid):** la app debe enviarlo (formulario de cobro, paso 5). Hasta entonces esas llamadas devuelven 400.
3. **Earnings del profesor:** los campos actuales se mantienen; si se quiere envoltorio `data`, se cambia el parser del profesor en el mismo PR.
4. **`createdByName` en vista admin:** ¿se muestra el nombre del admin o solo "Admin"? El alumno nunca lo ve.
5. **`note` del cobro:** ¿visible para el alumno en su historial? Propuesta: no.

Nuevos modelos Flutter: `BalanceMovementModel` (fromJson, sin `createdByName` en alumno), repositorio con paginación `{page, limit, total, items}`.

Pendiente de verificar: forma exacta de la respuesta actual de `confirmBooking` y `confirmManualPayment` (no se leyó el cuerpo completo del `res.json`).
