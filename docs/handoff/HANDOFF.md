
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
