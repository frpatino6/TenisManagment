# Handoff

Actualizado: 2026-12-28 (spec 020 Done, fixes de UI mergeados)

## Estado
- En `main` y en `Done`: specs 001, 002, 003, 004, 005, 006, 007, 008, 011, 020 y 022.
- Versiones: backend 3.9.0 (desplegado en Render, `/health` ok) y app 3.3.0+6 en repo; web publicada sigue en 3.2.1 (no se desplegó la web nueva).
- Spec 020 (suspensión de club) mergeada (PR #216): 403 `TENANT_SUSPENDED` en rutas de escritura de alumno/profesor/analítica/`/payments/init`; solo lectura y etiqueta "club suspendido" para alumno; agenda de profesor en solo lectura; webhook Wompi procesa pagos previos; caché de estado con invalidación en `TenantService.updateTenant`; aviso global sin reintentos (`appProviderRetry`); `tenantActive` en listas de clubes; header `X-Tenant-ID` obligatorio en escrituras del profesor (móvil usa `AppHttpClient` y tenant por defecto). Tests: backend unit + `club-suspension.test.ts`, Flutter unit/widget, integration test `mobile/integration_test/020_club_suspended_flow_test.dart`.
- PR #215 mergeado: menos espacio entre "Acciones rápidas" y la botonera; montos de "Mi balance" sin recortarse (FittedBox).
- Specs validadas contra el código y decisiones del PO adoptadas (2026-12-28):
  - **Approved** (listas para implementar): 009, 010, 013, 015, 017, 019, 021. Orden recomendado: 009 → 010 → 013 → 015 → 017 → 019 → 021.
  - **Draft** pospuestas a propósito (decisiones registradas): 012, 014, 016, 018.
- `main` se reescribió el 2026-12-17 para quitar `Co-Authored-By` de 8 commits. Otras copias del repo deben hacer `git reset --hard origin/main`.
- Tests de integración en `mobile/integration_test/`: `booking_flow_test`, `004_cancellation_refund_test`, `005_money_traceability_test`, `006_notifications_reminders_test` (requiere backend local con `JOBS_SECRET`), `007_*`, `011_owner_panel_test`, `ranking_flow_test`, `020_club_suspended_flow_test` (helpers en `helpers/`).
- Spec 006 mergeada (PR #209): avisos por correo (Brevo) y recordatorios con cron externo.

Ejecutar un test de integración en el emulador Android (AVD `Pixel_8_API_35`, encender con `~/development/android-sdk/emulator/emulator -avd Pixel_8_API_35`; el test 020 requiere `--flavor prod`):
`cd mobile && flutter test integration_test/<archivo> --flavor prod -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:3012/api --dart-define=TEST_USER_PASSWORD='Test123!'`
Antes: backend local `cd backend && PORT=3012 RATE_LIMIT_MAX=1000000 RATE_LIMIT_AUTH_MAX=1000000 npm run dev`.

## Siguiente
- Implementar specs Approved en orden recomendado: 009 → 010 → 013 → 015 → 017 → 019 → 021.
- Una tarea pequeña por agente, anunciando el costo.
- Specs 012, 014, 016, 018 pospuestas con decisiones registradas; no implementar.
- 008 ya Done (pospuesta); Wompi se configura a mano en el piloto.

## Decisiones vigentes
- Alta simple: elegir un club de la lista une al alumno al instante. Club oculto con "Visible en el directorio"; tope 20 clubes.
- Profesores solo por invitación; correos con Firebase Auth; contraseña mínimo 8 con número; `email_verified` obligatorio al vincular por correo.
- Ranking oculto en el piloto; botones "próximamente" ocultos. Confirma el rival; 48 h → club valida (decisión 5, confirmada 2026-12-28).
- Cancelación (004): plazo por club 2-72 h (defecto 24), devolución al saldo, profesor/admin devuelven todo, sin multas.
- Dinero (005): saldo suficiente solo en clubes con pago en línea; "cobrado" excluye `wallet`; al profesor sí le cuentan las clases pagadas con saldo; "gastado" del alumno excluye `wallet`; el profesor no gana la clase devuelta. Fórmula confirmada: `MoneyReportService`, cobrado = `paid` sin `wallet`, "saldo a favor" aparte.
- Horas de reservas y horarios: se guardan como hora del club etiquetada UTC; comparar con `ClubTime` (backend) y `clubNow()` (app). Zona fija America/Bogota.
- **Nunca** poner `Co-Authored-By` en commits.
- Tras un despliegue pedido, subir y mergear la versión y la caché de hosting sin preguntar.
- Dudas de producto: agentes `product-owner`/`ceo`, no al usuario. No mencionar rotación de contraseñas de Atlas.
- Trabajar en el repo principal; worktrees solo si el usuario lo pide, y borrarlo al terminar con el PR abierto.
- Al mergear una spec, marcarla `Done`. Antes de decir qué sigue, revisar los PR mergeados.
- No pedir al usuario que compruebe cosas; verificarlas uno mismo. Hacer solo lo pedido.
- CodeGraph: usar `codegraph explore` en vez de grep/find.
- Subagentes de implementación de specs: usar `general` con `opencode-go/deepseek-v4.1-flash` (fijado en `.opencode/opencode.jsonc`). `code-reviewer` está configurado con `opencode-go/deepseek-v4-pro`, pero falla por región ("Allow models hosted in China"); si falla, usar `general` con `opencode-go/deepseek-v4.1-flash` como revisor de solo lectura, o activar la opción en OpenCode.
- Cada spec en su rama desde `main`; al terminarla completo: code review (bloqueantes corregidos), integration test nuevo que corra en el emulador Android validando todo el flujo, luego commit/push/PR/merge cuando el dueño lo pida. Tras mergear, bump de versiones (backend y app) y comprobar `/health`.
- Decisiones del PO en `docs/strategy/decisiones-del-dueno.md` (sección "Decisiones del PO (2026-12-28)").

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
10. 020, observaciones no bloqueantes del review: `_buildHeaders` pisa `X-Tenant-ID` explícito; aviso global de suspensión no se limpia al cerrar sesión; caché de estado por proceso; `validateTenantAccess` lee BD en cada request; tenant inexistente responde 403 sin `code`.

## Contexto crítico
- Entorno local: `cd backend && npm run dev` (Atlas `tennis_mgmt`, lee `backend/.env`); emulador Android API 35 (`Pixel_8_API_35`, binario en `~/development/android-sdk/emulator/emulator`); simulador iOS: abrir `/Applications/Xcode.app/Contents/Applications/DeviceHub.app` y `cd mobile && flutter run -d B574A96E-9F42-4A36-B9B1-12C424C55A40 -t lib/main_dev.dart`; landing `cd landing && npm start`.
- Usuarios de prueba (`Test123!`): `est1/prof1/admin1` (biosalud), `est2/prof2/admin2` (hacienda-el-carmen), `super`, todos `@tennis.test`. `est1` pertenece a los dos clubes.
- En Atlas tocar solo `tennis_mgmt`.
- Render: `backend/.npmrc` (`include=dev`) es necesario para compilar; no quitarlo. Wompi rechaza direcciones de retorno con `localhost`.
- Si un integration test falla dentro de `captureAppErrors`, el test se cuelga y no corre la limpieza: pararlo y cancelar a mano las reservas de prueba que queden en biosalud.
- En macOS no existe `timeout`: usar `perl -e 'alarm N; exec @ARGV' <cmd>`; correr tests con `run_in_background`, sin `sleep`.
- Los e2e del backend fallan al azar en paralelo; usar `npx jest --runInBand`; los tests de integración del backend usan `npx jest --config config/jest/jest.integration.config.js`.
- `flutter analyze` muestra errores de `mobile/build/ios` y avisos previos; ignorar. Los avisos de nombre de archivo de tests 004/005/020 son esperados.
- Un hook formatea Dart al editar; formatear solo archivos tocados.
- `ensureUser` del mailer invalida usuarios Firebase no verificados. `EmailService` es SMTP (invitar profesores); la bienvenida usa Firebase.
- `gcloud` requiere `export CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.12`.
- El test 020 suspende `hacienda-el-carmen` y lo reactiva al final; si falla, reactivarlo a mano.

## Prompt para la próxima sesión
Lee `AGENTS.md` y este archivo. Siguiente: implementar la spec 009 en rama propia `feature/009-...` desde `main`, una tarea por agente con `opencode-go/deepseek-v4.1-flash`. Responder en español, corto y sencillo; hacer solo lo pedido. No commitear ni desplegar sin pedirlo; al terminar la spec completa: code review, integration test en emulador Android y luego PR/merge si el dueño lo pide.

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

## Handoff: 2026-12-23 (videos de CourtHub y textos en español)

### Current Task State
Video demo terminado y aceptado: `brag-output/brag.mp4` (50 s, 1920x1080, modo noche, con música). Plan de videos en `brag-output/plan-videos.md`. Se entregó en el chat una propuesta de post de LinkedIn. Textos de la app corregidos, sin commit.

### Key Decisions
- El usuario pidió modo noche, escena del admin viendo la cancha y ritmo más lento. Aceptó 50 s.
- Pantallas reales capturadas con tests de widgets y datos ficticios; el checkout de Wompi está recreado.
- Torneos y ranking sí existen y se pueden mostrar; no decir que el ranking es "verificado" (el rival no confirma, spec 009 Draft).

### Modified Files (rama `fix/panel-profesor-servicio-y-hora`, desde main, sin commit)
- `mobile/lib/features/professor/domain/models/class_schedule_model.dart`: hora 24h sin AM/PM, `typeLabel`.
- `mobile/lib/features/professor/presentation/widgets/schedule_widget.dart`: usa `typeLabel`.
- `mobile/lib/features/tenant_admin/domain/models/tenant_booking_model.dart`: `statusLabel`, `CourtInfo.typeLabel`.
- `mobile/lib/features/tenant_admin/presentation/widgets/tenant_booking_card.dart`: estado en español; oculta "Sin profesor" en alquileres.
- `mobile/lib/features/tenant_admin/presentation/screens/tenant_booking_details_screen.dart`: tipo de cancha en español.
- Tests de ambos modelos.

### Blockers / Open Questions
- Audio nunca escuchado por Claude (el visor de VS Code no reproduce AAC; usar QuickTime).
- Se ofreció una versión vertical del video para LinkedIn/Instagram; sin respuesta.
- `brag-output/` y `.claude/skills/brag/` sin trackear; no commitear sin pedirlo. `.gitignore` deja pasar `package.json` dentro de `brag-output/composition/`.
- Visto y no corregido: "1 clases" en el panel del profesor; "Padel" sin tilde en `court_model.dart`.

### Next Steps
1. Si el usuario quiere: commit y PR de la rama fix.
2. Versión vertical 1080x1920 y siguientes videos del plan.
3. Pendientes del handoff anterior (verificar contra git: main ya tiene #190).

### Critical Context
- Recapturar pantallas: copiar `brag-output/capture/capture_test.dart` (y `capture_admin_test.dart`, que lo importa) a `mobile/test/_brag_capture/`, `flutter test <archivo> --update-goldens`, borrar la carpeta.
- Re-renderizar: copiar PNG a `brag-output/composition/assets/`; en `composition/`: `npx hyperframes check` y `render --quality high --output ../brag.mp4` (sale de 34 s). Luego extraer `brag.jpg` en 24.5s, hornearlo como frame 0 guardando como `brag-34s.mp4`, y `python3 slow.py` (pausas y audio; genera `brag.mp4` de 50 s).
- `brag-34s.mp4` es intermedio; `brag-claro.mp4` es la versión clara antigua. Publicar solo `brag.mp4`.
- No usar en publicaciones las cifras de la landing ($1.800/mes, $99/mes).

### Model Summary
- Video final `brag-output/brag.mp4`, 50 s, modo noche, aceptado.
- Flujo: reserva de cancha, Wompi, clase, profesor, admin, cierre courthub.co (responde 200).
- Textos en español corregidos en rama fix, sin commit; tests de professor y tenant_admin pasan.
- Plan de 10 videos en `brag-output/plan-videos.md`.
- Último tema: publicar en LinkedIn (texto y horario entregados en chat).
- Ofrecido: versión vertical.

### Handoff Context (paste into next session)
Lee `AGENTS.md` y este archivo. Rama `fix/panel-profesor-servicio-y-hora` con cambios sin commit; no commitear ni hacer push sin que el usuario lo pida.
Video final en `brag-output/brag.mp4`; plan en `brag-output/plan-videos.md`.
Los archivos de producción del video se borraron a pedido del usuario: en `brag-output/` solo quedan `brag.mp4` y `plan-videos.md`. Los pasos para regenerarlo en "Critical Context" ya no aplican.
Responder en español, corto y sencillo.

---
---

## Handoff: 2026-12-27T19:41:51Z (auto-saved before compaction)

### Compaction Metadata
- Trigger: auto
- Custom instructions: (none)
- Transcript: /Users/fernando/.claude/projects/-Users-fernando-Developer-Apps-TenisManagment/ae5d2a29-1c47-4496-9a51-d0ea4bde0ebd.jsonl
- CWD: /Users/fernando/Developer/Apps/TenisManagment

### Last User Message (transcript tail)
(unavailable)

### Last Assistant Message (transcript tail)
En el club de prueba Biosalud quedaron varios partidos y puntos de `est1` y `est2`.

### Git Snapshot
- Branch: feature/ranking-visible
- Status:
 M backend/src/__tests__/unit/RankingService.test.ts
 M backend/src/__tests__/unit/RecordMatchResultUseCase.test.ts
 M backend/src/application/controllers/MatchController.ts
 M backend/src/application/services/RankingService.ts
 M backend/src/application/use-cases/RecordMatchResultUseCase.ts
 M backend/src/domain/entities/Match.ts
 M backend/src/domain/repositories/IMatchRepository.ts
 M backend/src/domain/repositories/IUserRankingRepository.ts
 M backend/src/infrastructure/database/models/MatchModel.ts
 M backend/src/infrastructure/repositories/MongoMatchRepository.ts
 M backend/src/infrastructure/repositories/MongoUserRankingRepository.ts
 M backend/src/presentation/routes/match.ts
 M docs/handoff/HANDOFF.md
 M mobile/integration_test/helpers/e2e_api.dart
 M mobile/integration_test/helpers/e2e_ui.dart
 M mobile/lib/core/router/app_router.dart
D  mobile/lib/docs/handoff/HANDOFF.md
 M mobile/lib/features/home/presentation/widgets/quick_actions_grid.dart
 M mobile/lib/features/matches/domain/repositories/match_repository.dart
 M mobile/lib/features/matches/infrastructure/repositories/http_match_repository.dart
 M mobile/lib/features/matches/presentation/providers/match_providers.dart
 M mobile/lib/features/matches/presentation/providers/match_providers.g.dart
 M mobile/lib/features/matches/presentation/screens/report_match_screen.dart
 M mobile/lib/features/professor/presentation/screens/professor_home_screen.dart
 M mobile/lib/features/ranking/infrastructure/repositories/http_ranking_repository.dart
 M mobile/lib/features/ranking/presentation/providers/ranking_providers.dart
 M mobile/lib/features/ranking/presentation/providers/ranking_providers.g.dart
 M mobile/lib/features/ranking/presentation/screens/ranking_screen.dart
 M mobile/lib/features/ranking/presentation/widgets/ranking_podium.dart
 M mobile/lib/features/ranking/presentation/widgets/ranking_tile.dart
 M mobile/lib/features/tenant_admin/presentation/screens/tenant_admin_home_screen.dart
 M mobile/test/core/router/app_router_invitation_test.dart
 M mobile/test/core/router/role_route_policy_test.dart
 M mobile/test/features/home/presentation/widgets/quick_actions_grid_test.dart
 M mobile/test/features/ranking/presentation/screens/ranking_screen_test.dart
?? backend/src/__tests__/unit/RankingRepositories.test.ts
?? backend/src/__tests__/unit/ResolveMatchUseCase.test.ts
?? backend/src/application/use-cases/GetPendingMatchesUseCase.ts
?? backend/src/application/use-cases/MatchError.ts
?? backend/src/application/use-cases/ResolveMatchUseCase.ts
?? backend/src/application/utils/
?? backend/src/domain/repositories/IClubPlayerRepository.ts
?? backend/src/infrastructure/repositories/MongoClubPlayerRepository.ts
?? mobile/integration_test/ranking_flow_test.dart
?? mobile/lib/features/matches/domain/models/club_player.dart
?? mobile/lib/features/matches/domain/models/pending_match.dart
?? mobile/lib/features/ranking/presentation/providers/ranking_user_provider.dart
?? mobile/lib/features/ranking/presentation/widgets/pending_matches_panel.dart
?? mobile/lib/features/ranking/presentation/widgets/report_match_launcher.dart
?? mobile/test/features/matches/
?? mobile/test/features/ranking/infrastructure/
- Recent commits:
89d994d0 Merge pull request #192 from frpatino6/fix/total-reporte-deudas
271eecdf chore: bump backend version to 3.7.1
0b98196d fix: include pending payments in the debt report total
365f010a test: add debt report integration test for the club admin
1265cdfb Merge pull request #191 from frpatino6/fix/panel-profesor-servicio-y-hora

### Model Summary
- Tarea terminada: los 5 puntos del ranking ELO en `feature/ranking-visible` (desde main), publicado el 2026-12-27 (PR #193): backend 3.8.0 en Render y web 3.2.0 en Firebase.
- Resultado reportado por alumno queda pendiente hasta que el rival confirme o rechace (vence a 7 días); profesor y admin registran directo.
- Podio tocable y botón "Registrar partido" con todos los alumnos activos del club; solo alumnos compiten en la tabla.
- La Raza se reinicia cada mes (hora de Bogotá), de forma perezosa al consultar o registrar.
- Profesor y admin tienen tarjeta "Ranking"; corregidos los avisos de overflow en sus inicios.
- Pruebas: integración `ranking_flow_test.dart` pasa en emulator-5554; `flutter test` 639/639; backend 1074/1076 (2 de carga con `socket hang up`).
- No verificado: vencimiento a 7 días y reinicio mensual en dispositivo; app contra el backend de Render.
- El rival no recibe aviso: ve el pendiente solo al abrir Ranking.
- El usuario preguntó si ya terminó; se le confirmó que sí y que falta publicar solo si lo pide.

### Handoff Context (paste into next session)
Ranking ya publicado; nada pendiente de él. Sin publicar: APK/AAB de Android (no pedido). Siguiente propuesto: volver a la landing (informe de problemas).
Repetir prueba: `cd backend && RATE_LIMIT_MAX=100000 RATE_LIMIT_AUTH_MAX=100000 npm run dev`, luego
`cd mobile && flutter test integration_test/ranking_flow_test.dart --flavor prod -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:3000/api --dart-define=TEST_USER_PASSWORD=<la de los usuarios de prueba>`.
Datos de prueba: solo base `tennis_mgmt`, club biosalud; quedaron partidos y puntos entre usuarios @tennis.test.
Tras desplegar, La Raza de meses anteriores queda en cero; los puntos de partidos antiguos sin control se conservan.
Responder en español, breve y sencillo.

---
---

## Handoff: 2026-12-28T15:37:03Z (auto-saved before compaction)

### Compaction Metadata
- Trigger: auto
- Custom instructions: (none)
- Transcript: /Users/fernando/.claude/projects/-Users-fernando-Developer-Apps-TenisManagment/ae5d2a29-1c47-4496-9a51-d0ea4bde0ebd.jsonl
- CWD: /Users/fernando/Developer/Apps/TenisManagment

### Last User Message (transcript tail)
(unavailable)

### Last Assistant Message (transcript tail)
(unavailable)

### Git Snapshot
- Branch: feature/006-avisos-y-recordatorios
- Status:
 M backend/src/application/use-cases/CancelBookingUseCase.ts
 M backend/src/domain/repositories/CancellationRepositories.ts
 M backend/src/infrastructure/config/index.ts
 M backend/src/infrastructure/database/models/BookingModel.ts
 M backend/src/infrastructure/repositories/MongoCancellationRepositories.ts
 M backend/src/infrastructure/services/EmailService.ts
 M docs/handoff/HANDOFF.md
?? backend/src/application/use-cases/SendRemindersUseCase.ts
?? backend/src/domain/repositories/ReminderBookingRepository.ts
?? backend/src/domain/services/NotificationPort.ts
?? backend/src/infrastructure/repositories/MongoReminderBookingRepository.ts
?? backend/src/infrastructure/services/EmailNotificationAdapter.ts
- Recent commits:
5e60cd0e Merge pull request #206 from frpatino6/chore/cache-hosting-tuteo
901fff03 chore: hosting cache after publishing the landing
91a3be16 Merge pull request #205 from frpatino6/fix/landing-tuteo
7763adb5 fix: address the reader as tú across the landing
ac00b708 Merge pull request #204 from frpatino6/chore/cache-hosting-corta

### Model Summary
- Ranking ELO publicado (PR #193): resultados de alumnos confirmados por el rival; web 3.2.1.
- Landing revisada y publicada en courthub.co (PR #197–#208): formulario de demo apunta a la API de producción y acepta teléfono con espacios; el usuario confirmó que el interesado de prueba llegó (lo borra él).
- Accesibilidad, página más corta, tuteo, sin códigos de Google de relleno, y seis hallazgos de la última revisión corregidos.
- Backend en producción: 3.8.4 (`canchas` opcional en calculator-leads).
- El usuario pidió no quitar funciones anunciadas: las specs se hacen aparte.
- Otro agente trabaja la spec 006 en la carpeta principal (rama `feature/006-avisos-y-recordatorios`, cambios sin commit): no tocar esa rama; usar worktree temporal.
- Pendiente: IDs reales de Google Ads/Analytics, prueba con lector de pantalla real, APK de Android sin publicar en tienda.

### Handoff Context (paste into next session)
Trabajo de ranking y landing terminado y publicado; nada en curso de esta sesión.
La spec 006 la lleva otro agente: `origin/main` avanzó (PR #207/#208), debe actualizar su rama antes del PR; se tocó una línea de `EmailService.ts` y el backend va en 3.8.4.
Para cambios nuevos: `git worktree add` temporal desde `origin/main`; desplegar backend (merge a main, Render) antes que la landing.
Landing: `cd landing && npm run build && firebase deploy --only hosting:courthub-landing`; luego commitear y mergear `landing/.firebase`.
Si el usuario pasa IDs de Google, añadir el script gtag en `landing/src/index.html` y el evento de conversión en la calculadora.
Responder en español, corto y sencillo; no commitear ni desplegar sin pedirlo.

---
---

## Handoff: 2026-12-28T17:47:04Z (auto-saved before compaction)

### Compaction Metadata
- Trigger: auto
- Custom instructions: (none)
- Transcript: /Users/fernando/.claude/projects/-Users-fernando-Developer-Apps-TenisManagment/ae5d2a29-1c47-4496-9a51-d0ea4bde0ebd.jsonl
- CWD: /Users/fernando/Developer/Apps/TenisManagment

### Last User Message (transcript tail)
(unavailable)

### Last Assistant Message (transcript tail)
Usé un worktree temporal y ya lo borré; la carpeta del otro agente no la toqué.

### Git Snapshot
- Branch: test/006-integration-avisos
- Status:
 M backend/src/application/controllers/TournamentController.ts
 M docs/handoff/HANDOFF.md
?? backend/src/__tests__/unit/TournamentCreateSchema.test.ts
?? backend/src/application/dtos/tournament.ts
?? mobile/integration_test/006_notifications_reminders_test.dart
- Recent commits:
6a33d027 Merge pull request #210 from frpatino6/chore/version-3.8.5
85e13dac chore: bump backend version to 3.8.5
f2650403 Merge pull request #209 from frpatino6/feature/006-avisos-y-recordatorios
26117acd docs: update handoff notes
37e1fb20 chore: add code-reviewer agent for OpenCode

### Model Summary
(TODO: fill after compaction — 8–12 bullets)

### Handoff Context (paste into next session)
(TODO: fill after compaction — 10–20 lines of concrete resume instructions)

---

## Handoff: 2026-12-28 (specs validadas y decisiones del PO)

- Validación contra código de las 12 specs pendientes (009–021 excepto 011): se confirmó que el código coincide con lo documentado y se anotaron las discrepancias.
- Agente `product-owner` adaptado desde OnPoint en `.opencode/agents/product-owner.md`; el dueño delegó las respuestas al PO y sus recomendaciones se adoptan como decisión confirmada.
- Specs Approved (listas para implementar): 009, 010, 013, 015, 017, 019, 020, 021. Orden recomendado: 020 → 009 → 010 → 013 → 015 → 017 → 019 → 021.
- Specs Draft pospuestas (decisiones registradas): 012, 014, 016, 018. No implementar hasta que se cumplan las condiciones.
- Hallazgos de código desactualizado en docs: 009 usa 7 días en vez de 48 h; 010 `/analytics/overview` aún mezcla cifras; 019 reprogramar admin ya existe (`PATCH /tenant/bookings/:id/reschedule`); 020 `BookingService` ya revisa `isActive` con error genérico; 014 ya tiene `Court.type` y precios por tipo.
- Siguiente paso: implementar 020 (suspensión de club) como primera tarea, una tarea pequeña por agente.
- Advertencia: no tocar 012, 014, 016, 018 hasta que el dueño lo pida; sus decisiones están registradas pero pospuestas a propósito.
- Decisiones del PO en `docs/strategy/decisiones-del-dueno.md` (sección "Decisiones del PO (2026-12-28)").
- Specs README actualizado: `docs/specs/README.md`.
- Tests de integración 006 requieren backend local con `JOBS_SECRET`.
- Versión backend: 3.8.5 (PR #213/#214).
- No commitear ni desplegar sin pedirlo.
