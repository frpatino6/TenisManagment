# 011 Panel del dueño: tasks

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/011-panel-del-dueno` (o `fix/011-panel-del-dueno`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Approved. Una tarea por agente, en orden.

1. db-schema-designer: modelo `AuditLog` (solo inserción) e índices. Archivos: `backend/src/infrastructure/database/models/AuditLogModel.ts`. Hecho cuando: esquema revisado y sin rutas de edición.
2. api-contract-writer: contrato y Zod de `/admin/leads`, `/admin/audit`, métricas cobrado/pendiente. Hecho cuando: documentado en `docs/specs/011-panel-del-dueno/design.md` y schemas definidos.
3. backend-implementer: casos de uso, repositorios, rutas, auditoría al activar/desactivar, tests Jest. Hecho cuando: `npx tsc --noEmit`, `npm run lint`, tests afectados pasan.
4. flutter-implementer: feature `owner_panel` (clubes, prospectos, métricas, auditoría) y guardia de rol. Hecho cuando: `flutter analyze` y `dart format` limpios.
5. flutter-test-generator: tests de lógica y widgets de la feature. Hecho cuando: pasan.
6. security-auditor: permisos, privacidad de prospectos, inmutabilidad de auditoría.
7. code-reviewer: revisión del PR completo.
