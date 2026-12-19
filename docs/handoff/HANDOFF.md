# Handoff

Actualizado: 2026-12-18 (spec 011 panel del dueño implementada, PR #187 abierto)

## Estado
- En `main` y en `Done`: specs 001, 002, 003, 004, 005, 007 y 022. Las demás siguen en `Draft` (011 incluida). PR mergeados hasta #187.
- Versiones: backend 3.5.2 (Render despliega solo al mergear en `main`; `/health` no muestra versión) y web 3.1.1 publicada en Firebase Hosting.
- Saldos iniciales: ejecutado `npm run balance:opening -- --apply` en `tennis_mgmt` (0 descuadrados, todos en 0).
- `main` se reescribió el 2026-12-17 para quitar `Co-Authored-By` de 8 commits. Otras copias del repo deben hacer `git reset --hard origin/main` (borra lo no subido).
- Tests de integración en `mobile/integration_test/`: `booking_flow_test`, `004_cancellation_refund_test`, `005_money_traceability_test` (helpers en `helpers/`). Pasaron en el simulador contra producción. El 004 se volvió a ejecutar tras el arreglo de zona horaria y pasa completo (clase empezada → 409; clase en 2 h → cancelable sin devolución); el #185 corrigió el test para usar la hora del club (`clubNow()`) y poner la reserva del admin a 30 días (la lista del admin pagina de 20 en 20, de la fecha más lejana a la más cercana).
- Spec 007 mergeada (#186, `Done`), backend 3.6.0. Reserva atómica con lock por cancha, bloqueos, calendario, precio calculado en el servidor.
- Spec 011 (panel del dueño): rama `feature/011-panel-del-dueno`, PR #187 mergeado, spec `Done`. Backend 3.7.0 (versión ya subida en commit aparte). Tras el code-review se corrigieron 3 menores (recordAudit obligatorio en `SuperAdminController`, mensajes de error amigables, esperas por condición en el test) y se rechazaron 3 a propósito. Pasan backend 76 suites/1033 tests, app 602 tests (antes de los últimos arreglos, luego owner_panel+router 24) e integración `011_owner_panel_test.dart`.
- Limitaciones 007: cobro Wompi real solo con tests unitarios; est2 quedó unido a biosalud por el test; 52 avisos de `flutter analyze` ya existían.
- Los tests 004/005 crean su reserva a 30 días; las reservas viejas de pruebas se acumulan en la lista del admin (borrar con script si vuelven a tapar la lista).
- Sin probar: tarjeta de profesor favorito y grilla de canchas del admin; pago real con Wompi.

Ejecutar un test (deja datos de prueba en biosalud):
`cd mobile && flutter test integration_test/<archivo> -d B574A96E-9F42-4A36-B9B1-12C424C55A40 --dart-define=TEST_USER_PASSWORD='Test123!'`

## Siguiente
- Elegir la siguiente spec (008 y 006 siguen en `Draft`).
- Spec 006 (avisos y recordatorios) en pausa por decisión del usuario. Sus decisiones ya están resueltas (correo primero y push después, SMTP Brevo, sin opción de apagar recordatorios, cron externo cada 10 min) pero sigue en `Draft`.
- Implementar con subagentes, una tarea pequeña por agente, anunciando el costo.

## Decisiones vigentes
- Alta simple: elegir un club de la lista une al alumno al instante. Club oculto con "Visible en el directorio"; tope 20 clubes.
- Profesores solo por invitación; correos con Firebase Auth; contraseña mínimo 8 con número; `email_verified` obligatorio al vincular por correo.
- Ranking oculto en el piloto; botones "próximamente" ocultos.
- Cancelación (004): plazo por club 2-72 h (defecto 24), devolución al saldo, profesor/admin devuelven todo, sin multas.
- Dinero (005): saldo suficiente solo en clubes con pago en línea; "cobrado" excluye `wallet`; al profesor sí le cuentan las clases pagadas con saldo; "gastado" del alumno excluye `wallet`; el profesor no gana la clase devuelta.
- Horas de reservas y horarios: se guardan como hora del club etiquetada UTC; comparar con `ClubTime` (backend) y `clubNow()` (app). Zona fija America/Bogota.
- **Nunca** poner `Co-Authored-By` en commits.
- Tras un despliegue pedido, subir y mergear la versión y la caché de hosting sin preguntar.
- Dudas de producto: agentes `product-owner`/`ceo`, no al usuario. No mencionar rotación de contraseñas de Atlas.
- Trabajar en el repo principal, sin worktrees. Agentes nuevos (no fork), brief corto con archivos exactos.
- Al mergear una spec, marcarla `Done`. Antes de decir qué sigue, revisar los PR mergeados.
- No pedir al usuario que compruebe cosas; verificarlas uno mismo. Hacer solo lo pedido.
- CodeGraph: usar `codegraph explore` en vez de grep/find.

## Pendientes
1. Fallos vistos al probar la 005: tarjeta de ganancias dice "Noviembre 2024" fijo; "Selecciona el método de pago" sigue visible tras elegirlo; negativos como "$-50.000"; "Promedio por Clase" parece contar canceladas (sin confirmar); "Por cobrar" solo probado en $0.
2. 005, menores de la revisión: un ajuste reintentado puede duplicarse; si falla guardar un movimiento solo queda en el log; la analítica del profesor mezcla sus clubes.
3. Probar en simulador 001, 002 y 003 (el usuario pidió solo la 004 por ahora).
4. Borrar el código sin usar de pago simulado (`TestController.ts`, `presentation/routes/test.ts`).
5. Sin campo de zona horaria por club.
6. Confirmar `FIREBASE_WEB_API_KEY` y `APP_WEB_URL` en Render (sin verificar).
7. Botón de reenviar bienvenida en el panel del dueño (`/Users/fernando/Developer/Apps/admin-environments`) con `POST /api/admin/tenants/:id/admin-invite`.
8. Arreglar `ng build` de la landing (presupuesto de `dashboard-preview.scss`; ruta `blog/:slug` sin `getPrerenderParams`).
9. Menores: `requireRole` responde `{error:'Forbidden'}`; `details: error.message` en `FirebaseAuthController`; 001 (500 en pago sin `eventsKey`, `any` en `verifyWebhookSignature`); 003 (mensajes crudos del backend, `catch (_)` en `sendPasswordResetEmail`, restos de `/ranking`).

## Contexto crítico
- Entorno local: `cd backend && npm run dev` (Atlas `tennis_mgmt`, lee `backend/.env`); simulador: abrir `/Applications/Xcode.app/Contents/Applications/DeviceHub.app` y `cd mobile && flutter run -d B574A96E-9F42-4A36-B9B1-12C424C55A40 -t lib/main_dev.dart`; landing `cd landing && npm start`.
- Usuarios de prueba (`Test123!`): `est1/prof1/admin1` (biosalud), `est2/prof2/admin2` (hacienda-el-carmen), `super`, todos `@tennis.test`. `est1` pertenece a los dos clubes.
- En Atlas tocar solo `tennis_mgmt`.
- Render: `backend/.npmrc` (`include=dev`) es necesario para compilar; no quitarlo. Wompi rechaza direcciones de retorno con `localhost`.
- Si un integration test falla dentro de `captureAppErrors`, el test se cuelga y no corre la limpieza: pararlo y cancelar a mano las reservas de prueba que queden en biosalud.
- En macOS no existe `timeout`: usar `perl -e 'alarm N; exec @ARGV' <cmd>`; correr tests con `run_in_background`, sin `sleep`.
- Los e2e del backend fallan al azar en paralelo; usar `npx jest --runInBand`.
- `flutter analyze` muestra errores de `mobile/build/ios` y avisos previos; ignorar. Los dos avisos de nombre de archivo de los tests 004/005 son esperados.
- Un hook formatea Dart al editar; formatear solo archivos tocados.
- `ensureUser` del mailer invalida usuarios Firebase no verificados. `EmailService` es SMTP (invitar profesores); la bienvenida usa Firebase.
- `gcloud` requiere `export CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.12`.

## Prompt para la próxima sesión
Lee `AGENTS.md` y este archivo. Siguiente: confirmar el merge del PR #186 y marcar la 007 como `Done`; la 006 está en pausa. Responder en español, corto y sencillo; hacer solo lo pedido. No commitear ni desplegar sin pedirlo.

---

## Handoff: 2026-12-18T18:10:14Z

### Model Summary
- Spec 007 (gestión de canchas) implementada en `feature/007-gestion-canchas`; PR #186 abierto, sin mergear.
- Backend 3.6.0: reserva atómica con lock por cancha, borrar cancha (409 con reservas futuras), bloqueos, calendario, reserva del admin a nombre del alumno, precio calculado en el servidor.
- Revisión del code-reviewer: todos los hallazgos corregidos (precio por centro, Wompi recalcula, cancha gratis, clase con cancha respeta bloqueos, admin de otro club → 403).
- Pasan backend (72 suites/1005 tests), app (585 tests) e integración 007 (UI y API), 004 y 005 contra backend local.
- Spec 006 en pausa por decisión del usuario.
- Limitación: cobro Wompi real solo con tests unitarios.

### Handoff Context (paste into next session)
Leer `AGENTS.md` y este archivo. El usuario debe mergear el PR #186 (Render despliega solo); después marcar la spec 007 como `Done`. No commitear ni desplegar sin pedirlo. Para correr tests de integración: backend local en PORT 3012 con `RATE_LIMIT_MAX=1000000 RATE_LIMIT_AUTH_MAX=1000000` y `--dart-define=API_BASE_URL=http://localhost:3012/api`. En macOS no hay `timeout`; usar `perl -e 'alarm N; exec @ARGV'` y `run_in_background`. Responder en español, corto y sencillo.

---

## Handoff: 2026-12-18T21:00:00Z

### Current Task State
Spec 011 (panel del dueño) construida de punta a punta. Rama `feature/011-panel-del-dueno`, PR #187 abierto y sin mergear. Tres commits: feat, chore (backend 3.7.0) y fix (hallazgos del review).

### Key Decisions
- `pending` en métricas = pagos pendientes + devengado (recomendación del product-owner, spec 005); desglose en `pendingPayments` y `accrued`; nunca se suma a `collected`.
- Desactivar un club solo bloquea reservas nuevas, sin borrar datos (recomendación del CEO). Se añadió el chequeo en `BookingService.createBooking` porque no existía.
- El panel no crea clubes (queda para la 013).
- `/admin` usa `firebaseAuthMiddleware` + `requireSuperAdmin`: la app envía token Firebase y antes solo aceptaba JWT propio. `admin-environments` no llama a `/api/admin`.
- Review: corregidos recordAudit obligatorio, mensajes amigables y esperas por condición; rechazados a propósito: auditoría que no bloquea la acción, `{error}` en el 400 de listTenants, correo/teléfono visibles en prospectos.

### Modified Files
- `backend/src/application/controllers/{OwnerPanelController,SuperAdminController}.ts`, `application/use-cases/OwnerPanelUseCases.ts`, `application/services/BookingService.ts`, `presentation/routes/admin.ts`, modelo y repos `AuditLog`/leads, `infrastructure/di/ownerPanelFactory.ts` y sus tests.
- `mobile/lib/features/owner_panel/`, `core/router/{app_router,role_route_policy}.dart`, tests y `integration_test/011_owner_panel_test.dart` (+ `waitUntilGone` en `helpers/e2e_ui.dart`).

### Blockers / Open Questions
- Merge de #187 por el usuario. Detalle de club "solo cifras agregadas" no verificado en pantalla.

### Next Steps
1. Mergear #187, marcar spec 011 `Done`, revisar `/health`.
2. Specs 008 (cobros Wompi, el CEO recomienda posponer) y 006 (en pausa) siguen en `Draft`.
3. Pendientes 1-9 de la lista de arriba.

### Critical Context
- El test 011 deja en Atlas un prospecto "Club E2E ..." descartado y filas de auditoría (no se pueden borrar); siempre reactiva `hacienda-el-carmen`.
- Correr el test: backend local `PORT=3012 RATE_LIMIT_MAX=1000000 RATE_LIMIT_AUTH_MAX=1000000 npm run dev` y `--dart-define=API_BASE_URL=http://localhost:3012/api`. Usuario `super@tennis.test` / `Test123!`.
- Si falla un integration test, reactivar a mano el club desactivado.

### Model Summary
- 011 completa: backend (AuditLog, leads, audit, métricas, búsqueda), app (4 pestañas), test de integración, seguridad sin bloqueantes, review corregido.
- Backend 3.7.0. PR #187 pendiente de merge por el usuario.
- 008 y 006 sin empezar.

### Handoff Context (paste into next session)
Lee `AGENTS.md` y este archivo. Siguiente: confirmar el merge del PR #187, marcar la spec 011 `Done` y verificar `/health` en Render. No commitear ni desplegar sin pedirlo. Responder en español, corto y sencillo; agentes nuevos con brief corto.

---
