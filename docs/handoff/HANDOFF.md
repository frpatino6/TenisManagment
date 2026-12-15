
---

## Handoff: 2026-12-10 21:47

### Current Task State
Setup completo para trabajar con Claude y app corriendo en iOS Simulator con backend local contra Atlas. Pendiente solo decisiones menores (ver Blockers). Rama `main`; los commits de docs, `.claude/`, landing e iOS ya están hechos y empujados (HEAD `36325691`). Sin commitear: `backend/package.json` (script `seed:existing-tenants`) y `backend/scripts/seed-existing-tenants.ts`.

### Key Decisions
- Docs reorganizados bajo `docs/` (architecture, analysis, deployment, deployment/ci-cd, testing, guides, sprints); README de cada módulo se quedan junto al código.
- `.cursorrules`, Cursor y Linear eliminados. Fuente de verdad: `AGENTS.md`; `CLAUDE.md` = `@AGENTS.md`. Ramas ya no usan `TEN-XXX`.
- `.claude/` copiado/adaptado de Vaulted: 11 agentes, 5 skills (seguridad/review/design), hooks (`block-dangerous`, `block-secrets`, `format-dart`), rules de tests. Sin CodeGraph (no hay `.codegraph/`).
- `.mcp.json`: servidor Firebase (`firebase mcp --dir mobile --only core,auth`); `.gitignore` raíz con excepciones a `*.json`.
- Landing: se reconstruyeron `angular.json`, `tsconfig.app.json`, `tsconfig.spec.json` (nunca estuvieron en git por `*.json` ignorado).
- iOS: app creada en Firebase (`1:147485418255:ios:d3186a747d1cc1daae147a`), `GoogleService-Info.plist`, CocoaPods eliminado (plugins vía Swift Package Manager), deployment target 15.0.
- Datos: se borraron usuarios y datos transaccionales de `tennis_mgmt` (Atlas, cluster compartido `mycoffecluster`); se conservaron `tenants` (con config Wompi), `systemconfigs`, `services`, `courts`.

### Modified Files
- `AGENTS.md`, `CLAUDE.md`, `.claude/**`, `.mcp.json`, `.gitignore` — setup Claude
- `docs/**` — reorganización; `docs/README.md` es el índice
- `landing/angular.json`, `landing/tsconfig.app.json`, `landing/tsconfig.spec.json`
- `mobile/ios/**`, `mobile/lib/firebase_options.dart`, `mobile/lib/core/config/firebase_config.dart`
- `mobile/integration_test/test_credentials.dart` + 3 tests: contraseña vía `--dart-define=TEST_USER_PASSWORD`
- `backend/.env.example` y `mobile/scripts/seed_tournament.js`: URI de Atlas reemplazada por placeholder / `process.env.MONGO_URI`
- `backend/scripts/seed-existing-tenants.ts` (nuevo, sin commit) + script npm `seed:existing-tenants`
- `backend/.env` (ignorado): MONGO_URI a `tennis_mgmt`, `FIREBASE_PROJECT_ID/PRIVATE_KEY/CLIENT_EMAIL`, `FIREBASE_WEB_API_KEY`

### Blockers / Open Questions
- **Contraseña del cluster Atlas sin rotar** y sigue en el historial de git (usuario `frpatino6Coffe`, compartido con otros proyectos). `s4ntiago` (cliente1@gmail.com) también en historial. Rotación la hace el usuario.
- Usuario preguntó si acortar la contraseña `Test123!` (mínimo 6 chars en Firebase); sin respuesta.
- `GoogleService-Info.plist` no está ignorado por git; decidir si se versiona.
- Login con Google no probado; falta confirmar proveedor Google y cliente OAuth iOS en Firebase.
- `.gitignore` de `landing/.firebase` y `*.json` raíz: revisar nada sensible se versione.
- Login en la pantalla del simulador no verificado visualmente (solo por API).

### Next Steps
1. Probar login en el simulador con `est1@tennis.test` / `Test123!` y ver dashboards de los 3 roles.
2. Commitear `backend/scripts/seed-existing-tenants.ts` y `backend/package.json` (rama + PR si se prefiere).
3. Rotar la contraseña de Atlas y actualizar `backend/.env`.
4. Decidir contraseña más corta y/o versionar el plist.
5. Revisar docs desactualizados (README raíz menciona despliegue Render; infra GCP fue retirada).

### Critical Context
- Xcode 27.2: no existe `Simulator.app`; se abre con `open /Applications/Xcode.app/Contents/Applications/DeviceHub.app`.
- App iOS: `cd mobile && flutter run -d B574A96E-9F42-4A36-B9B1-12C424C55A40 -t lib/main_dev.dart` (apunta a `http://localhost:3000`).
- Backend local: `cd backend && npm run dev` (lee `backend/.env`, Mongo = Atlas `tennis_mgmt`). Firebase Admin habilitado. El login de la app es Firebase Auth + `GET /api/auth/firebase/me`.
- Usuarios (contraseña `Test123!`): `est1`, `prof1`, `admin1` (tenant biosalud), `est2`, `prof2`, `admin2` (hacienda-el-carmen), `super`, todos `@tennis.test`.
- Respaldo de lo borrado: `/private/tmp/claude-501/s/556764321356/scratchpad/backup-tennis_mgmt/` (temporal).
- `gcloud` requiere `export CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.12`.
- Atlas contiene también `tenisManagment`, `_prod`, `_uat`, `vaulted`, `cafeDB`: tocar solo `tennis_mgmt`.
- npm omite install-scripts por defecto (esbuild, etc.); builds funcionan igual.

### Model Summary
- Objetivo: dejar Tennis listo para trabajar solo con Claude y correr en iOS Simulator con backend local.
- Docs reorganizados en `docs/`; `.cursorrules`/Linear/Cursor eliminados.
- `AGENTS.md` + `.claude/` (agentes, skills, hooks, rules) adaptados de Vaulted.
- Firebase MCP configurado en `.mcp.json`.
- Landing arrancó en `localhost:4200` tras reconstruir los archivos de Angular.
- App Flutter corre en iPhone 17 Pro (dev entrypoint) con Firebase iOS configurado.
- Backend local conecta a Atlas `tennis_mgmt` con Firebase Admin habilitado.
- Datos de prueba borrados y 7 usuarios nuevos con emails cortos y contraseña conocida.
- Pendiente: rotar contraseña de Atlas, commitear script de seed, probar login en pantalla.

### Handoff Context (paste into next session)
Lee `AGENTS.md` y este archivo. Estado: rama `main`, solo faltan por commitear `backend/package.json` y `backend/scripts/seed-existing-tenants.ts`.
Para levantar todo: (1) `cd backend && npm run dev` (puerto 3000, Atlas `tennis_mgmt`, necesita `backend/.env`; si falta, recrear con MONGO_URI, JWT_SECRET, FIREBASE_*, FIREBASE_WEB_API_KEY). (2) Abrir DeviceHub: `open /Applications/Xcode.app/Contents/Applications/DeviceHub.app`. (3) `cd mobile && flutter run -d B574A96E-9F42-4A36-B9B1-12C424C55A40 -t lib/main_dev.dart`. (4) Landing: `cd landing && npm start` (puerto 4200).
Login de prueba: `est1@tennis.test` / `Test123!` (también prof1, admin1, est2, prof2, admin2, super).
Restricciones: no commitear sin pedirlo; no tocar otras bases del cluster Atlas; subagentes sonnet con briefs cortos; respuestas breves.
Pendiente del usuario: rotar contraseña de Atlas (está en el historial de git).

---

## Handoff: 2026-12-14

### Current Task State
Spec 001 (seguridad y permisos) terminada y **mergeada** a `main` (PR #163, `fb719319`; backend 3.1.0). Spec 002: solo la tarea 0 (hotfix de `/firebase/register`) hecha, **sin commit**, en el worktree `/Users/fernando/Developer/Apps/TenisManagment-002` (rama `fix/002-firebase-register`, creada antes del merge). No se comprobó si el merge desplegó algo.

### Key Decisions
- El usuario pidió la 002 sin subagentes; la 001 se hizo directamente con Sonnet. La app no la usa nadie todavía.
- El usuario prefiere trabajar en el repo principal, no en worktrees.
- 001: alumnos se unen a un club con código (sin lista abierta); Wompi sin firma o sin `eventsKey` se rechaza; `/api/professor` y `/api/student` eliminadas; secretos de pago ocultos en el JSON (`backend/src/presentation/jsonReplacer.ts`).
- Las specs 001 y 002 siguen marcadas `Draft` en `docs/specs/`.

### Modified Files
- 001: ver PR #163.
- 002 (sin commit): `FirebaseAuthController.ts`, `dtos/auth.ts`, `middleware/firebaseAuth.ts`, `routes/firebaseAuth.ts`, `mobile/.../auth_service.dart`, sus tests y `firebase-register-route.test.ts`.

### Blockers / Open Questions
- **URGENTE:** el repo es público y la contraseña actual de MongoDB Atlas (usuario `frpatino6Coffe`) está en su historial. La cambia el usuario en Atlas > Database Access. Luego actualizar `MONGO_URI` en `backend/.env`, en `/Users/fernando/Developer/Apps/admin-environments/backend/.env` y donde haya despliegues. Se ofreció poner el repo en privado; sin respuesta.
- 002: ¿profesores solo por invitación? ¿correo de bienvenida con Firebase Auth?
- Aviso de GitGuardian por la clave iOS de Firebase: clave de cliente, sin acción.

### Next Steps
1. Cambiar la contraseña de Atlas.
2. 002 tarea 0: traer `main` a la rama, commit, PR. La app actual no envía token: desplegar backend y app a la vez.
3. Menores de la revisión de la 001: error 500 en vez de 4xx al iniciar pago sin `eventsKey`; `any` en `verifyWebhookSignature`; tests de `joinTenantByCode` y `_requestJoinCode`; dos comentarios mal ubicados.
4. Subir `mobile/pubspec.yaml` (3.0.1) antes de desplegar la web.
5. Probar los tres roles en el simulador.
6. Resto de la spec 002.

### Critical Context
- El backend vincula cuentas por correo sin exigir correo verificado (riesgo abierto, añadir a 002).
- Wompi en `tennis_mgmt`: solo claves de prueba, cobro apagado, 0 transacciones.
- Varias llamadas del profesor en la app no envían `X-Tenant-ID`; el backend lo tolera a propósito.
- `flutter analyze` muestra miles de errores de `mobile/build/ios` (generados); ignorar.
- Entorno local: ver el handoff del 2026-12-10.

### Model Summary
- 001 mergeada (PR #163), backend 3.1.0, 707 tests backend y 463 Flutter en la rama.
- Sin probar en simulador ni contra Wompi/Firebase reales.
- 002 tarea 0 sin commit en worktree aparte.
- Contraseña de Atlas expuesta en repo público: pendiente.
- Nadie usa la app.
- Menores de la revisión pendientes.
- Specs en `Draft`.
- Despliegue tras el merge sin verificar.

### Handoff Context (paste into next session)
Lee `AGENTS.md` y este archivo. `main` incluye la spec 001.
Pregunta primero si ya cambió la contraseña de Atlas.
Luego: `cd ../TenisManagment-002 && git status` para terminar la tarea 0 de la 002.
Tests: `cd backend && npm test`; `cd mobile && flutter test`.
Responder en español, corto y en lenguaje sencillo; hacer solo lo pedido.
No commitear ni desplegar sin pedirlo. En Atlas tocar solo `tennis_mgmt`.

---

## Handoff: 2026-12-15

### Current Task State
Spec 002 (acceso y registro) terminada y **mergeada** en `main` (PR #166, `ccb84bf4`, backend 3.2.0). También mergeadas: #164 (hotfix `/firebase/register`, backend 3.1.1) y #165 (menú de perfil con `Material`). Rama actual: `main`, limpia salvo `docs/handoff/HANDOFF.md`. Nada probado en simulador ni contra Firebase/Wompi reales. No se comprobó qué despliega el merge a `main`.

### Key Decisions
- Spec 002 aprobada por el dueño: profesores solo por invitación; correos con Firebase Auth; contraseña mínimo 8 con un número (regla en `PasswordSchema`, `dtos/auth.ts`, y consola de Firebase); `email_verified` obligatorio al vincular por correo (`/verify` y `/register`) y para `tenant_admin`/`super_admin` aunque ya estén vinculados por uid; botón de reenviar bienvenida.
- 3c (botón de reenviar en la app) movida: va en el panel del dueño (otro proyecto, `/Users/fernando/Developer/Apps/admin-environments`), usando `POST /api/admin/tenants/:id/admin-invite` (solo `super_admin`).
- Las dudas de producto/negocio se resuelven con los agentes `product-owner`/`ceo`, no preguntando al usuario (memoria `preguntas-al-ceo-po`).
- Trabajar en el repo principal, sin worktrees. Agentes nuevos (no fork), `sonnet`, briefs cortos.
- Profesor sin ficha o sin `ProfessorTenant` activo cuenta como `pendingInvitation: true` (aceptado; nadie usa la app aún).

### Modified Files
- Backend: `FirebaseAuthController.ts` (rol en `/verify` con 409 `ROLE_REQUIRED`, `pendingInvitation`, `email_verified`), `dtos/auth.ts`, `SuperAdminController.ts`, `routes/admin.ts`, `config/index.ts` (`FIREBASE_WEB_API_KEY`, `APP_WEB_URL`), `application/services/TenantAdminInviteService.ts`, `domain/services/PasswordSetupMailer.ts`, `infrastructure/services/FirebasePasswordSetupMailer.ts`, tests en `__tests__/unit/`.
- Mobile: `features/auth/` (`choose_role_screen.dart`, `pending_invitation_screen.dart`, `auth_service.dart`, `auth_provider.dart`, `user_model.dart`, `register_screen.dart`), `core/router/app_router.dart`, tests en `mobile/test/`.
- Landing: botón "Ingresar" (`header.html/.ts`, `environments/*` con `appUrl`, `header.spec.ts`).
- Docs: `docs/specs/002-acceso-y-registro/` (`contract.md` nuevo, requisitos y tareas actualizados). Specs 001 y 002 siguen con `Status` sin pasar a Done.

### Blockers / Open Questions
- Para desplegar: definir `FIREBASE_WEB_API_KEY` y `APP_WEB_URL` en Render (sin ellas el alta de club marca el correo como `failed` y el reenvío da 503).
- Backend y app deben desplegarse a la vez (la app vieja no envía token al registrar ni el rol en Google).
- `ng build` de la landing falla por errores previos: presupuesto de `dashboard-preview.scss` y ruta `blog/:slug` sin `getPrerenderParams`.
- Subir `mobile/pubspec.yaml` antes de desplegar la web.
- 0a de la spec (revisar si hay `super_admin`/`tenant_admin` no creados por el dueño en la base) sin hacer.

### Next Steps
1. Revisar qué despliega el push a `main` (workflows en `.github/workflows/`).
2. Probar en simulador los tres roles y el flujo de Google con elección de rol / "Pendiente de invitación".
3. Botón de reenviar bienvenida en el panel del dueño (admin-environments).
4. Arreglar `ng build` de la landing.
5. Menores pendientes de la spec 001: 500 en vez de 4xx al iniciar pago sin `eventsKey`; `any` en `verifyWebhookSignature`; tests de `joinTenantByCode` y `_requestJoinCode`.
6. Menores sin tocar: `details: error.message` filtra mensajes internos en `FirebaseAuthController`; límite de reenvío de 60 s en memoria (una sola instancia).
7. Marcar specs 001/002 como Done.

### Critical Context
- La vinculación por correo exige `email_verified`; el reseteo de contraseña por correo de Firebase verifica el correo, por eso el admin invitado puede entrar tras crear su contraseña. `ensureUser` del mailer invalida (contraseña aleatoria + revoca tokens) a un usuario Firebase existente no verificado.
- El `EmailService` existente es SMTP (invitar profesores); el correo de bienvenida usa Firebase (`sendOobCode` con `X-Firebase-Locale: es`).
- Un test e2e de `/health` falló una vez (401) y luego pasó; posible flaky por rate limit.
- `flutter analyze` muestra errores de `mobile/build/ios` (generados); ignorar. Entorno local: handoff del 2026-12-10.
- No mencionar rotación de contraseñas (el usuario decidió no hacerla).

### Model Summary
- Spec 002 completa y mergeada (PR #166, backend 3.2.0); #164 y #165 también.
- Rol en primer ingreso con Google, pantalla de pendiente de invitación, bienvenida al admin del club con reenvío, `email_verified`, contraseña 8+número y botón "Ingresar".
- Auditoría de seguridad y revisión de código hechas; hallazgos corregidos.
- 755 tests backend y tests Flutter de auth en verde; CI verde.
- Sin probar en simulador ni con Firebase/Wompi reales.
- Reenvío de bienvenida va en el panel del dueño, no en la app.
- Faltan variables en Render y arreglar `ng build` de la landing.
- Dudas de producto: preguntar a PO/CEO, no al usuario.

### Handoff Context (paste into next session)
Lee `AGENTS.md` y este archivo. `main` incluye las specs 001 y 002 (backend 3.2.0).
Primero: revisar qué despliega el push a `main` y probar en simulador (`flutter run -d B574A96E-9F42-4A36-B9B1-12C424C55A40 -t lib/main_dev.dart`, backend con `cd backend && npm run dev`; usuarios `est1`/`prof1`/`admin1`@tennis.test, contraseña `Test123!`).
Tests: `cd backend && npm test`; `cd mobile && flutter test`.
Responder en español, corto, sencillo; hacer solo lo pedido; dudas de producto al agente `product-owner`/`ceo`.
Subagentes: nuevos, `sonnet`, briefs cortos con archivos exactos. No commitear ni desplegar sin pedirlo. En Atlas tocar solo `tennis_mgmt`.

---

## Handoff: 2026-12-15 (noche)

### Current Task State
Spec 022 (alta simple de estudiantes) terminada y **mergeada** en `main` (PR #170, `92ed2592`, backend 3.3.0). `main` también trajo trabajo ajeno (uat, cuadrícula de canchas del administrador, localización). Sin probar en simulador. Rama actual: `main`, limpia.

### Key Decisions
- Decisión del dueño: reservar y entrar a un club debe ser lo más simple posible. Elegir un club de la lista une al alumno al instante; el administrador NO aprueba nada (se eliminó todo el flujo de solicitudes: modelo, rutas y pantallas).
- Se conserva: directorio (`GET /api/student-dashboard/tenants/directory`, solo id/nombre/logo), unión directa (`POST /api/student-dashboard/tenants/:tenantId/join`, solo rol student, límite 20/15 min, tope de 20 clubes activos → 409), interruptor "Visible en el directorio" (`PATCH /api/tenant/directory-listing`, `listedInDirectory` también en `GET /api/tenant/me`; club oculto → 404 en la lista, sigue entrando por código/QR). `tenants/available` y `joinStudentByCode` sin cambios.
- App: `/select-tenant` muestra tus clubes y debajo "Otros clubes" con "Unirme" (excluye los ya vinculados); botón "Cerrar sesión" siempre visible en el AppBar.
- Las dudas de producto van a los agentes `product-owner`/`ceo`, no al usuario. No mencionar rotación de contraseñas (el usuario decidió no hacerla).
- Spec 022 se numeró así porque 003 ya existía (`003-limpieza-pantallas-medias`); revisar `docs/specs/` antes de numerar.

### Modified Files
- Backend: `TenantService.ts` (`listDirectory`, `joinStudentToDirectoryTenant`, `setListedInDirectory`), `StudentDashboardController.ts`, `TenantAdminController.ts`, `routes/studentDashboard.ts`, `routes/tenant.ts`, `dtos/joinRequest.ts` (solo `JoinTenantParamsSchema` y `DirectoryListingBodySchema`), `application/services/TenantMembershipLimitError.ts`, `TenantModel.ts` (`listedInDirectory`), tests en `__tests__/unit/`.
- Mobile: `features/tenant/` (`select_tenant_screen.dart`, `tenant_service.dart`, `directory_tenant_model.dart`, `tenant_directory_provider.dart`, `tenant_directory_section.dart`), `features/tenant_admin/` (interruptor `directory_listing_switch.dart`, `tenant_config_model.dart`, provider), tests espejo.
- Docs: `docs/specs/022-alta-simple-estudiantes/` (requirements y tasks ya reflejan el flujo sin aprobación), fila 022 en `docs/specs/README.md`.

### Blockers / Open Questions
- Nada probado en simulador: login con Google, "Unirme" a Biosalud tras estar en Hacienda El Carmen, club oculto, cierre de sesión.
- Pendiente de la spec 002: variables `FIREBASE_WEB_API_KEY` y `APP_WEB_URL` en Render; botón de reenviar bienvenida en el panel del dueño (otro proyecto); `ng build` de la landing falla por errores previos; subir `mobile/pubspec.yaml` antes de desplegar la web.
- Qué despliega el push a `main` sin verificar (los workflows de GitHub Actions se eliminaron en PR #167; revisar `docs/deployment/`).
- Menores: `requireRole` responde `{error:'Forbidden'}` fuera del formato estándar; `details: error.message` filtra mensajes internos en `FirebaseAuthController`; menores de la spec 001 (500 en pago sin `eventsKey`, `any` en `verifyWebhookSignature`).

### Next Steps
1. Probar en el simulador los flujos de la 002 y la 022 (casos de prueba entregados en la conversación: Google con elección de rol, registro con contraseña 8+número, "Unirme", club oculto).
2. Revisar cómo se despliega ahora (sin GitHub Actions) y definir variables en Render.
3. Botón de reenviar bienvenida en el panel del dueño (`/Users/fernando/Developer/Apps/admin-environments`) con `POST /api/admin/tenants/:id/admin-invite`.
4. Marcar specs 001, 002 y 022 como Done.
5. Arreglar `ng build` de la landing.

### Critical Context
- Un test e2e de rendimiento en backend (`edge-cases-and-performance.test.ts`, "100 sequential requests"/`/health`) es inestable por tiempos; si falla solo, repetir.
- Un hook formatea archivos Dart al editarlos; al usar `dart format` en carpetas se reformatean archivos ajenos: formatear solo los tocados.
- Al mergear PR con `main` movido pueden aparecer conflictos (pasó en `tenant_admin_provider.dart`); resolver y revalidar.
- Usuarios de prueba: `est1/prof1/admin1/super@tennis.test`, contraseña `Test123!` (la regla nueva exige 8+número en registros nuevos; el login no valida la regla).
- Entorno local: ver handoff del 2026-12-10.

### Model Summary
- Spec 002 y 022 mergeadas (PR #166 y #170), backend 3.3.0.
- Alta simple: lista de clubes, "Unirme" inmediato, sin aprobación del administrador.
- Interruptor de club privado conservado; tope 20 clubes; rol student obligatorio en directorio y unión.
- Pantalla de selección siempre ofrece cerrar sesión y "Otros clubes".
- Auditorías de seguridad hechas en ambas specs, hallazgos corregidos.
- Backend 775 tests y Flutter 514 en verde tras el merge con `main`.
- Sin pruebas manuales en simulador ni con Firebase real.
- Pendientes: variables en Render, reenvío en panel del dueño, landing `ng build`, deploy sin verificar.

### Handoff Context (paste into next session)
Lee `AGENTS.md` y este archivo. `main` incluye specs 001, 002 y 022 (backend 3.3.0).
Primero: probar en simulador (`cd backend && npm run dev`; `cd mobile && flutter run -d B574A96E-9F42-4A36-B9B1-12C424C55A40 -t lib/main_dev.dart`; usuarios `est1`/`prof1`/`admin1`@tennis.test, `Test123!`).
Tests: `cd backend && npm test`; `cd mobile && flutter test`.
Responder en español, corto y sencillo; hacer solo lo pedido. No hacer preguntas de producto al usuario: usar los agentes `product-owner` y `ceo`.
Agentes nuevos (no fork), `sonnet`, briefs cortos con archivos exactos, tareas pequeñas en paralelo si no comparten archivos.
No commitear ni desplegar sin pedirlo. Revisar `docs/specs/` antes de numerar una spec nueva. En Atlas tocar solo `tennis_mgmt`.

---
