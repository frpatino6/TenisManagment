# Tareas 001

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/001-seguridad-permisos` ; nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft | Rama: feature/001-seguridad-permisos

1. backend-implementer: firma Wompi obligatoria. Files: `WompiAdapter.ts`, `PaymentController.ts`, tests. Hecho cuando: sin firma/clave rechaza y los tests cubren 3 casos.
2. backend-implementer: dueño y club en horarios del profesor (delete, block, unblock, complete, cancel-booking). Files: `ProfessorDashboardController.ts`, tests. Hecho cuando: otro profesor recibe 403.
3. backend-implementer: rol admin en rutas de escritura de torneos. Files: `routes/tournament.ts`, middleware, tests. Hecho cuando: estudiante recibe 403 en escritura.
2b. USUARIO (manual, antes de la tarea 1): migración Wompi pasos a, b y d (consulta de solo lectura de clubes con Wompi activo sin `eventsKey`, pedir y cargar claves, marcar "pendiente de configurar"). Hecho cuando: lista de clubes revisada y claves cargadas.
2c. backend-implementer: estado "cobro online pendiente de configurar" para clubes con Wompi sin `eventsKey` (pago manual). Files: servicio de pagos, `TenantModel.ts` si hace falta, tests. Hecho cuando: test con club sin clave devuelve pendiente y no ofrece cobro online.
3b. backend-implementer: comprobar club del usuario en rutas con `extractTenantId` (tournament, match, ranking, payment, professorDashboard, studentDashboard) y vínculo alumno-club por código del club (sin código válido 403; el admin comparte y cambia el código). Files: `application/middleware/tenant.ts`, `routes/*.ts`, `StudentDashboardController.ts`, tests. Hecho cuando: test por ruta (miembro 200, ajeno 403), test de unión con código válido, inválido y ausente y el webhook de pago sigue funcionando.
4. backend-implementer: unificar rutas duplicadas del profesor (tras confirmar uso). Files: `routes/index.ts`, `server.ts:88,94`, `professor*.ts`. Hecho cuando: una sola definición de `/api/professor-dashboard`, `/me` filtra por club, test de supertest que lo comprueba y app sigue funcionando.
4b. backend-implementer: `routes/test.ts` fuera de producción. Files: `server.ts`/`routes/index.ts`, test. Hecho cuando: test con `NODE_ENV=production` responde 404 en `simulate-wompi-payment`.
5. flutter-implementer: pantalla super admin y redirect por rol. Files: `app_router.dart`, pantalla nueva. Hecho cuando: `flutter analyze` limpio.
6. flutter-test-generator: tests del redirect y la pantalla. Files: `mobile/test/core/router/`.
7. security-auditor: revisar tareas 1 a 4b (firma, dueño, roles, club, rutas, test.ts). Hecho cuando: sin hallazgos altos.
8. code-reviewer: revisar el PR completo.
