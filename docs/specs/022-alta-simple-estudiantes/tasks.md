# Tareas 022

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/022-alta-simple-estudiantes`; nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft | Rama: feature/022-alta-simple-estudiantes

1. backend-implementer: modelo de solicitud de unión (club, alumno, estado, fecha; índice único por alumno+club pendiente) y campo "visible en directorio" en el club. Files: `infrastructure/database/models/JoinRequestModel.ts` (nuevo), `TenantModel.ts`, `domain/` repositorio. Hecho cuando: modelo e índices con tests.
2. backend-implementer: directorio (solo id, nombre, logo), crear solicitud, consultar estado. Files: `StudentDashboardController.ts`, `routes/studentDashboard.ts`, `TenantService.ts`, schema Zod, límite de peticiones. Hecho cuando: tests cubren 1 a 5 y 9 de requirements y que `tenants/available` no cambia.
3. backend-implementer: listar, aprobar y rechazar solicitudes del club (solo admin del club, filtrado por su club). Files: `TenantAdminController.ts`, rutas de admin, `TenantService.ts`. Hecho cuando: tests cubren 6 y 7, y 403 entre clubes.
4. flutter-implementer: `/select-tenant` con lista del directorio, botón "Solicitar unirme", estado pendiente/rechazada; código y QR como atajo. Files: `features/tenant/presentation/screens/select_tenant_screen.dart`, providers y repositorio de `features/tenant/`, `app_router.dart`.
5. flutter-implementer: pantalla de solicitudes pendientes en el panel del administrador. Files: `features/` del admin del club (por verificar carpeta).
6. flutter-test-generator: tests de lista, solicitud, estado y aprobación. Files: `mobile/test/features/tenant/`.
7. security-auditor: revisar fuga de datos en el directorio, solicitudes cruzadas entre clubes, ruta de `BookingService.ts:370` sin membresía y abuso por volumen.
8. code-reviewer: revisar el PR completo.
