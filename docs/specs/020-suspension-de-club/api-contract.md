# Contrato API — 020 Suspensión de club

Status: Done
Fuente: `requirements.md` (Approved), `design.md`, `tasks.md` tarea 1.

## Error de club suspendido

Cuando una petición autenticada llega con `X-Tenant-ID` de un club con `isActive=false` a una ruta bloqueada (ver tablas), la API responde:

- HTTP `403`
- Body exacto:

```json
{
  "success": false,
  "message": "Este club está suspendido temporalmente",
  "code": "TENANT_SUSPENDED"
}
```

- Constantes en backend: `TENANT_SUSPENDED_CODE`, `TENANT_SUSPENDED_MESSAGE` y `buildTenantSuspendedResponse()` en `backend/src/application/dtos/tenantSuspension.ts`.
- El chequeo se hace en servidor tras `extractTenantId`; no filtra datos de otros clubes ni del club suspendido.
- No se crea reserva, pago, transacción, movimiento de saldo ni horario al recibir este error.
- La app no reintenta automáticamente ante `TENANT_SUSPENDED`; muestra el mensaje al usuario.
- Si el usuario pertenece a varios clubes, el bloqueo solo aplica a las peticiones cuyo `X-Tenant-ID` es el club suspendido; con otro `X-Tenant-ID` activo opera normal.
- Al reactivar el club (`isActive=true`), las rutas dejan de responder `TENANT_SUSPENDED` (con la caché TTL de `design.md`, hasta 30-60 s).

## Rutas bloqueadas (`requireActiveTenant` → 403 `TENANT_SUSPENDED`)

### Alumno — `/api/student-dashboard`

| Método | Ruta | Motivo |
|---|---|---|
| POST | `/api/student-dashboard/book-court` | Crea reserva de cancha |
| POST | `/api/student-dashboard/book-lesson` | Crea reserva de clase |
| POST | `/api/student-dashboard/bookings/:id/cancel` | Cancela reserva (escritura) |
| GET | `/api/student-dashboard/bookings/:id/cancellation-preview` | Parte del flujo de cancelación |

### Profesor — `/api/professor-dashboard`

| Método | Ruta | Motivo |
|---|---|---|
| PUT | `/api/professor-dashboard/profile` | Edita perfil en el club |
| PUT | `/api/professor-dashboard/schedule/:classId/confirm` | Confirma clase |
| PUT | `/api/professor-dashboard/schedule/:scheduleId/cancel` | Cancela clase |
| POST | `/api/professor-dashboard/schedules` | Crea horario |
| POST | `/api/professor-dashboard/schedules/batch` | Crea horarios en lote |
| DELETE | `/api/professor-dashboard/schedules/:scheduleId` | Elimina horario |
| PUT | `/api/professor-dashboard/schedules/:scheduleId/block` | Bloquea horario |
| PUT | `/api/professor-dashboard/schedules/:scheduleId/unblock` | Desbloquea horario |
| PUT | `/api/professor-dashboard/schedules/:scheduleId/complete` | Completa clase |
| PUT | `/api/professor-dashboard/schedules/:scheduleId/cancel-booking` | Cancela reserva |

### Analítica del profesor — `/api/professor-dashboard/analytics`

Todas bloqueadas cuando el `X-Tenant-ID` es un club suspendido (hoy esta ruta no extrae tenant; la tarea 4 debe añadir `extractTenantId` + `requireActiveTenant`):

| Método | Ruta |
|---|---|
| GET | `/api/professor-dashboard/analytics/overview` |
| GET | `/api/professor-dashboard/analytics/revenue` |
| GET | `/api/professor-dashboard/analytics/bookings` |
| GET | `/api/professor-dashboard/analytics/students` |
| GET | `/api/professor-dashboard/analytics/revenue/breakdown` |
| GET | `/api/professor-dashboard/analytics/bookings/breakdown` |
| GET | `/api/professor-dashboard/analytics/revenue/trend` |
| GET | `/api/professor-dashboard/analytics/bookings/trend` |
| GET | `/api/professor-dashboard/analytics/students/breakdown` |
| GET | `/api/professor-dashboard/analytics/students/trend` |
| GET | `/api/professor-dashboard/analytics/occupancy/details` |

### Pagos — `/api/payments`

| Método | Ruta | Motivo |
|---|---|---|
| POST | `/api/payments/init` | Inicia pago/transacción; rechazar sin crear transacción |

### Rutas de club ya bloqueadas por `requireTenantAccess` (alinear forma del error)

Hoy ya responden `403` con `{ success: false, error: "Forbidden", message: "Tenant inactivo" }` porque `TenantService.validateTenantAccess` rechaza `isActive=false`. Deben quedar bloqueadas; al envolverlas con `requireActiveTenant` (o al reutilizar la constante) deben responder el body con `code: "TENANT_SUSPENDED"`:

- `/api/tenant/*` (panel de admin del club) — todas las rutas bajo `extractTenantId` + `requireTenantAccess`; queda permitida solo `GET /api/tenant/me` (no usa tenant header; ver abajo).
- `/api/ranking/elo` (GET) y `/api/ranking/race` (GET).
- Partidos en `/api/matches`: `POST /api/matches`, `GET /api/matches/opponents`, `GET /api/matches/pending`, `POST /api/matches/:id/confirm`, `POST /api/matches/:id/reject`.
- Torneos: todas las rutas de `/api/tournaments` que pasan por `member` (`extractTenantId` + `requireTenantAccess`), tanto las de lectura como las de escritura.

### Endpoints de unión a club (fuera del middleware de header)

`POST /api/student-dashboard/tenants/join`, `POST /api/student-dashboard/tenants/:tenantId/join`, `POST /api/professor-dashboard/tenants/join` no reciben `X-Tenant-ID` del club destino; no se enrutan con `requireActiveTenant`. Ya no permiten unirse a un club inactivo porque `TenantService` exige `isActive: true` al buscar por código, por directorio y al resolver el club.

## Rutas permitidas en club suspendido (solo lectura o cambio de club)

No deben llevar `requireActiveTenant`. Además, `requireTenantAccess`/`requireTenantAccessIfPresent` debe dejar pasar estas rutas aunque el club esté inactivo (hoy `validateTenantAccess` las rechaza con "Tenant inactivo"; la tarea 4 debe ajustar el chequeo de acceso de solo lectura sin quitar la validación de membresía).

### Alumno — `/api/student-dashboard` (lectura)

| Método | Ruta |
|---|---|
| GET | `/api/student-dashboard/activities` |
| GET | `/api/student-dashboard/me` |
| GET | `/api/student-dashboard/professors` |
| GET | `/api/student-dashboard/available-schedules` |
| GET | `/api/student-dashboard/professors/:professorId/schedules` |
| GET | `/api/student-dashboard/tenants/:tenantId/schedules` |
| GET | `/api/student-dashboard/all-available-schedules` |
| GET | `/api/student-dashboard/courts` |
| GET | `/api/student-dashboard/courts/:courtId/available-slots` |
| GET | `/api/student-dashboard/bookings` (reservas e historial en solo lectura) |
| GET | `/api/student-dashboard/tenants` (incluye el club con etiqueta "club suspendido") |
| GET | `/api/student-dashboard/tenants/available` |
| GET | `/api/student-dashboard/tenants/directory` |
| GET | `/api/student-dashboard/payments/history` |
| GET | `/api/student-dashboard/balance-movements` (saldo en solo lectura) |

### Profesor — `/api/professor-dashboard` (lectura de agenda)

| Método | Ruta |
|---|---|
| GET | `/api/professor-dashboard/me` |
| GET | `/api/professor-dashboard/students` |
| GET | `/api/professor-dashboard/schedule/by-date` |
| GET | `/api/professor-dashboard/schedule/today` |
| GET | `/api/professor-dashboard/schedule/week` |
| GET | `/api/professor-dashboard/earnings` |
| GET | `/api/professor-dashboard/schedules` |
| GET | `/api/professor-dashboard/tenants` |

### Preferencias y cambio de club (sin operación de reserva ni dinero)

No llevan `requireActiveTenant` para que el usuario pueda consultar y cambiar entre sus clubes:

| Método | Ruta |
|---|---|
| GET | `/api/student-dashboard/preferences` |
| POST | `/api/student-dashboard/preferences/favorite-professor` |
| DELETE | `/api/student-dashboard/preferences/favorite-professor/:professorId` |
| POST | `/api/student-dashboard/preferences/favorite-tenant` |
| DELETE | `/api/student-dashboard/preferences/favorite-tenant/:tenantId` |
| GET | `/api/student-dashboard/active-tenant` |
| POST | `/api/student-dashboard/active-tenant` |
| GET | `/api/professor-dashboard/active-tenant` |
| POST | `/api/professor-dashboard/active-tenant` |

### Otros permitidos

| Método | Ruta | Nota |
|---|---|---|
| GET | `/api/payments/transaction-status` | Consulta de estado, solo lectura |
| POST | `/api/payments/webhooks/wompi` | Webhook Wompi (ver abajo) |
| GET | `/api/payments/webhooks/wompi` | Health check del webhook |
| GET | `/api/tenant/me` | Info del club del admin sin tenant header |
| GET | `/api/config/version`, `/api/config/tenants/public` | Públicas; excluyen clubes inactivos |
| POST | `/api/public/leads`, `/api/public/calculator-leads` | Públicas |
| PUT/POST/DELETE | `/api/admin/*` | Super admin (suspender/reactivar club) sin `X-Tenant-ID` operativo |

## Nota de webhook Wompi

- `POST /api/payments/webhooks/wompi` queda **excluido** de `requireActiveTenant`: no depende del header `X-Tenant-ID` y debe seguir verificando la firma como hoy.
- Un pago iniciado antes de la suspensión se procesa y acredita normalmente aunque el club esté inactivo; no se pierde dinero ya cobrado.
- `POST /api/payments/init` sí está bloqueado: no se crean transacciones nuevas en un club suspendido.
- El admin del club y el super admin no tienen un flujo de webhook; la suspensión no altera el procesamiento de eventos pendientes.

## Notas de implementación

- `requireActiveTenant` se aplica por ruta después de `extractTenantId` (no como `router.use` global en `studentDashboard`/`professorDashboard`, porque hay GET de solo lectura y rutas de cambio de club que deben pasar).
- No existe `professor-dashboard.ts` en `presentation/routes/`; el archivo real es `professorDashboard.ts` y las rutas de analítica están en `analytics.ts`, montado en `/api/professor-dashboard/analytics`.
- Rutas montadas fuera de `/api`: `/api/professor-dashboard` y `/api/student-dashboard` se registran en `presentation/server.ts`; el resto cuelga de `/api` vía `presentation/routes/index.ts`.
- Reservas futuras de un club suspendido se dejan vivas; no se cancelan ni se mueven saldos automáticamente.
- Super admin: `deactivateTenant`/reactivar mantienen su respuesta actual; este contrato documenta el nuevo código de error para consumidores.
