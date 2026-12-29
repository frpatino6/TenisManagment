# Diseño 020

Status: Approved

## Capas
- Middleware (`application/middleware/tenant.ts`): nuevo `requireActiveTenant(tenantService)` que, con `req.tenantId`, consulta el club y responde 403 `TENANT_SUSPENDED` si `isActive=false`. Reutiliza el chequeo de `TenantService.ts:280`; no duplicar la regla.
- Rutas: aplicarlo tras `extractTenantId` en `studentDashboard.ts`, rutas de profesor que usan tenant (`professorDashboard.ts`, `professor-dashboard.ts`, `analytics.ts`) y `payment.ts` (`/init`). Excluir `/webhooks/wompi` y los GET de solo lectura (historial/saldo) si se confirma la propuesta.
- Servicio: `BookingService` (`:282`) y `bookCourt`/`bookLesson` quedan protegidos por el middleware; añadir además guarda en el servicio para llamadas internas (defensa en profundidad).
- Caché: lectura de `isActive` con TTL corto (30-60 s) en memoria para no sumar una consulta por request. Reactivación puede tardar hasta ese TTL (aceptado). **Propuesta.**

## Modelo de datos
Sin cambios. Opcional: `suspendedAt` y `suspensionReason` en `TenantModel` (campos opcionales, sin migración) para mostrar mensaje y auditar. **Propuesta.**

## Contrato API
- 403 `{ success: false, message: "Este club está suspendido temporalmente", code: "TENANT_SUSPENDED" }`.
- Super admin: `deactivateTenant` y su par de reactivar mantienen su respuesta; documentar el código nuevo.
- Mobile: interceptor de Dio/cliente HTTP traduce `TENANT_SUSPENDED` a un estado de la feature (provider Riverpod) y pantalla/aviso; sin textos fijos de "tenis".

## Seguridad
- El bloqueo es en servidor; la app solo informa.
- No filtrar datos de otros clubes en el mensaje. Webhook sigue verificando firma.
- Revisar que ninguna ruta alterna (rutas duplicadas, ver 001) evite el middleware.

## Pruebas
- Unit del middleware (activo, inactivo, sin tenant, club inexistente, caché).
- Unit de `BookingService` y de `initPayment` con club inactivo.
- Integración (supertest): alumno 403 en reservar y pagar; webhook 200; reactivar restablece.
- Flutter: provider/pantalla ante `TENANT_SUSPENDED`.
