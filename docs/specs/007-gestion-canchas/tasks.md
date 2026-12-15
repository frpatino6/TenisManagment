# 007 Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/007-gestion-canchas` (o `fix/007-gestion-canchas`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Una tarea por agente; ~40 llamadas máx cada una.

Fase A
1. db-schema-designer: modelo `CourtBlock` e índices. Done: esquema revisado, sin migración destructiva.
2. api-contract-writer: contrato de borrado 409, bloqueos y reserva por administrador (Zod). Done: contrato aprobado por architect.
3. backend-implementer: caso de uso borrar cancha seguro + tests. Files: TenantAdminController.ts, nuevo use-case. Done: tests verdes, `tsc` y lint limpios.
4. backend-implementer: bloqueos + validación en BookingService + control de doble reserva + tests.
4b. backend-implementer (puede ir primero y por separado, es un hueco existente): control atómico de doble reserva de cancha y de `Schedule`. Files: `BookingModel.ts`/`ScheduleModel.ts` (índice; revisar datos duplicados existentes antes de crearlo), `BookingService.ts:40-130,~340-395`, tests. Hecho cuando: test con `mongodb-memory-server` lanza dos reservas simultáneas y solo una se crea (la otra 409), para cancha y para horario de clase. Requiere aval del architect sobre el mecanismo (ver design.md).
5. backend-implementer: reserva desde administrador + tests.
6. flutter-implementer: borrado/desactivar y bloqueos en `features/tenant_admin`.
7. flutter-implementer: flujo "reservar para estudiante".
8. flutter-test-generator: tests de las tareas 6 y 7.
9. security-auditor: aislamiento por tenant, IDOR, roles, doble reserva (incluida 4b).
10. code-reviewer: revisión del PR.

Fase B (posponer)
11. flutter-implementer: calendario por columnas de cancha. Luego flutter-test-generator y code-reviewer.
