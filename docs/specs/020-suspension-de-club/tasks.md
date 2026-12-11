# Tareas 020

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/020-suspension-de-club` (o `fix/020-suspension-de-club`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Rama: `feature/020-suspension-de-club`. Orden estricto; una tarea por agente. No empezar sin aprobación del dueño.

1. api-contract-writer: contrato del error `TENANT_SUSPENDED` y alcance por ruta (bloqueadas vs solo lectura). Files: `docs/` del contrato, `backend/src/application/dtos/`. Done: lista de rutas cerrada y código documentado.
2. db-schema-designer (solo si se aprueba): `suspendedAt` y `suspensionReason` opcionales. Files: `TenantModel.ts`. Done: tsc ok, sin migración.
3. backend-implementer: `requireActiveTenant` + caché TTL + tests unit. Files: `application/middleware/tenant.ts`, `__tests__/unit/`. Done: tests de borde pasan.
4. backend-implementer: aplicar el middleware en rutas de alumno, profesor y pagos; guarda en `BookingService`; webhook excluido; tests de integración. Files: `presentation/routes/studentDashboard.ts`, `professorDashboard.ts`, `professor-dashboard.ts`, `analytics.ts`, `payment.ts`, `BookingService.ts`. Done: tsc, lint y tests tocados pasan.
5. flutter-implementer: manejo de `TENANT_SUSPENDED` y aviso claro. Files: `mobile/lib/core/` (cliente HTTP) y feature student. Done: analyze y format limpios.
6. flutter-test-orchestrator: tests del interceptor y del aviso. Done: tests nuevos pasan.
7. flutter-premium-ui-reviewer: revisar el aviso. Done: sin bloqueantes.
8. backend-implementer: tests de que el club suspendido aparece con etiqueta, lectura permitida, escritura rechazada y reservas futuras intactas. Done: tests pasan.
8b. security-auditor: revisar bypass por rutas alternas, webhook y caché. Done: informe sin críticos.
9. code-reviewer: revisar el PR completo. Done: sin bloqueantes.
