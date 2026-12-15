# 009 Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/009-confianza-ranking-torneos` (o `fix/009-confianza-ranking-torneos`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Bloqueada por decisión 5 y por 001 (rol en torneos); usa avisos de 006.

1. db-schema-designer: campos de estado en `Match` y migración a "confirmed". Done: diseño aprobado.
2. api-contract-writer: contrato de confirmar, rechazar y pendientes.
3. backend-implementer: casos de uso y cambio de `RecordMatchResultUseCase` + tests.
4. backend-implementer: vencimiento a 48 h y aviso al club + tests.
5. flutter-implementer: bandeja y acciones en `features/matches`.
6. flutter-test-generator: tests de la bandeja.
6b. backend-implementer: middleware de rol y filtro por tenant en `routes/tournament.ts` y casos de uso de torneo (este punto no depende de la decisión 5 y puede salir primero). Done: tests de 403 por rol en todas las mutaciones, 404 entre clubes; `tsc`, lint y tests verdes.
7. security-auditor: permisos, idempotencia, fraude básico.
8. code-reviewer: revisión del PR.

Alternativa S (si se mantiene pospuesta): backend-implementer agrega bandera "ranking visible" por club; flutter-implementer la respeta; code-reviewer revisa.
