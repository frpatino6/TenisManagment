# 008 Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/008-cobros-online-autoservicio` (o `fix/008-cobros-online-autoservicio`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Rama: `feature/008-cobros-online-autoservicio`. Bloqueada por 001 y por decisión de priorización.

1. db-schema-designer: campos cifrados y auditoría de cambios en Tenant. Done: diseño aprobado.
2. api-contract-writer: contrato `payment-settings`. Done: Zod y respuestas sin secretos.
3. backend-implementer: servicio de cifrado + caso de uso + ruta; enrutar `PUT /api/tenant/me` y `PUT /api/admin/tenants/:id` por él; mapper sin secretos en todas las respuestas de tenant. Files: `TenantAdminController.ts:100-110`, `SuperAdminController.ts:182`, `TenantModel.ts`. Done: tests de validación 400, respuesta sin secretos, valor cifrado en base; `tsc`, lint y tests verdes.
4. flutter-implementer: pantalla de configuración de cobros.
5. flutter-test-generator: tests de la pantalla.
6. Usuario (manual): definir clave de cifrado en Render y migrar llaves existentes, siguiendo la nota de migración (pasos a-d de requirements). Done: lista de clubes sin `eventsKey` revisada.
6b. backend-implementer: estado "pendiente de configurar" para clubes con Wompi activo sin `eventsKey` (oculta tarjeta, permite pago manual). Done: test unit del estado y de que el pago manual sigue disponible.
7. security-auditor: manejo de secretos, filtrado en respuestas, logs.
8. code-reviewer: revisión del PR.
