# 011 Panel del dueño: design

Status: Approved

## Capas
- Datos: modelo nuevo `AuditLog` (actorId, action, targetType, targetId, meta, createdAt; solo inserción, índice por createdAt y targetId). `LeadModel` ya existe (`clubName, contactName, email, phone, status`); no cambia.
- Dominio/aplicación: casos de uso para listar prospectos, cambiar estado de prospecto, consultar auditoría, y registrar auditoría dentro de activar/desactivar club en `SuperAdminController`/`TenantService`. Reusar `listTenants`, `activateTenant`, `deactivateTenant`, `getGlobalMetrics` existentes; separar cobrado/pendiente en las métricas (reusa lo hecho en 005).
- Presentación: rutas bajo `/admin` (ya protegidas con `authMiddleware` + `requireSuperAdmin`, `admin.ts:22-23`): `GET /leads`, `PATCH /leads/:id/status`, `GET /audit`.
- Flutter: feature `owner_panel` (Riverpod): clubes, prospectos, métricas, auditoría. Ruta protegida por rol en go_router.

## Contrato (respuesta estándar `{ success, data }`)
- GET /admin/leads?status=&page= : lista paginada.
- PATCH /admin/leads/:id/status {status} : Zod enum de LeadStatus.
- GET /admin/audit?page= : lista paginada, orden descendente.
- GET /admin/metrics : `{ collected, pending }` por separado.

## Seguridad
Solo super_admin; ningún dato personal de alumnos; auditoría inmutable (sin rutas de edición/borrado); datos de prospectos son personales (correo, teléfono) y solo los ve el dueño.

## Pruebas
Jest: permisos 403 por rol, cambio de estado, auditoría creada al activar/desactivar, métricas separadas. Flutter: redirección por rol y estados vacío/error/cargando.
