# Tareas 021

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/021-privacidad-y-datos` (o `fix/021-privacidad-y-datos`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Rama: `feature/021-privacidad-y-datos`. Orden estricto; una tarea por agente. No empezar sin aprobación del dueño (preguntas 1 a 7 cerradas como propuesta; falta que el contador valide el plazo). Obligatoria antes de publicar en tiendas.

1. Dueño (manual): validar con abogado/contador plazo de conservación y texto de la política; responder preguntas abiertas. Done: decisiones por escrito.
2. api-contract-writer: Zod y contrato de `DELETE /api/users/me` y `GET /api/users/me/export`, errores 409. Files: `application/dtos/`, `docs/`. Done: contrato documentado.
3. db-schema-designer: `deletedAt`/`anonymizedAt` y inventario de campos personales por modelo. Files: `AuthUserModel.ts`, modelos listados. Done: inventario completo, tsc ok, campos opcionales.
4. backend-implementer: anonimizadores por entidad + `ExportUserDataUseCase` + tests unit. Files: `application/use-cases/`, `domain/`, repositorios. Done: tests pasan.
5. backend-implementer: `DeleteAccountUseCase` (reglas de bloqueo, Firebase, idempotencia), rutas y límite de tasa + tests integración. Files: `application/use-cases/`, `presentation/routes/`. Done: tsc, lint y tests pasan.
6. flutter-implementer: pantallas de borrar y exportar con reautenticación. Files: `mobile/lib/features/` (perfil/ajustes). Done: analyze y format limpios.
6b. backend-implementer: tests de 409 (reservas futuras, saldo > 0), gracia de 14 días con reversión y anonimización de pagos y mensajes. Done: tests pasan.
7. flutter-test-orchestrator: tests del flujo y errores 409. Done: tests nuevos pasan.
8. flutter-implementer: actualizar política en landing y enlaces. Files: `landing/src/app/features/legal/privacy/`. Done: build ok, texto aprobado por el dueño.
9. flutter-premium-ui-reviewer: revisar pantallas. Done: sin bloqueantes.
10. security-auditor: revisar autorización, reautenticación, anonimización completa y exportación. Done: informe sin críticos.
11. code-reviewer: revisar el PR completo. Done: sin bloqueantes.
