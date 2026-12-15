# Handoff

Actualizado: 2026-12-15 (noche, tras cerrar la spec 003)

## Estado
- Mergeadas en `main`: specs 001, 002, 022 y 003 (PR #171). Backend 3.3.0. La 003 solo toca Flutter.
- PR #173 abierto (`docs/spec-003-done`): marca la 003 como Done; lo mergea el usuario.
- Specs 001, 002, 022 ya están en `Done`. Las demás (004 en adelante) siguen en `Draft`.
- Nada probado en simulador ni con Firebase/Wompi reales. Qué despliega el push a `main` sin verificar (los workflows de GitHub Actions se eliminaron en PR #167; ver `docs/deployment/`).

## Decisiones vigentes
- Alta simple: elegir un club de la lista une al alumno al instante, sin aprobación. Club oculto con interruptor "Visible en el directorio"; tope 20 clubes.
- Profesores solo por invitación; correos con Firebase Auth; contraseña mínimo 8 con número; `email_verified` obligatorio al vincular por correo.
- 003: recuperar contraseña conectado a Firebase; botones "próximamente" ocultos; ranking oculto en el piloto (la ruta `/ranking` redirige al inicio; la feature sigue en el código). Cancelar reserva del estudiante dice "Para cancelar, contacta al club" hasta la 004.
- Dudas de producto: agentes `product-owner`/`ceo`, no al usuario. No mencionar rotación de contraseñas de Atlas.
- Trabajar en el repo principal, sin worktrees. Agentes nuevos (no fork), brief corto con archivos exactos. Modelo: haiku para lo simple, sonnet si hace falta; opus solo si el usuario lo pide (lo pidió para revisar PR).
- CodeGraph instalado (`.codegraph/`, PR #172): usar `codegraph explore` en vez de grep/find; a los agentes `code-reviewer` indicarles por shell `codegraph explore` y prohibirles grep/rg/find.
- Antes de `git add -A` revisar `git status`: no colar archivos ajenos a la spec.

## Pendientes
1. Probar en simulador los flujos de 002, 022 y 003 (Google con elección de rol, registro 8+número, "Unirme", club oculto, recuperar contraseña, ranking oculto).
2. Revisar cómo se despliega ahora y definir `FIREBASE_WEB_API_KEY` y `APP_WEB_URL` en Render.
3. Botón de reenviar bienvenida en el panel del dueño (`/Users/fernando/Developer/Apps/admin-environments`) con `POST /api/admin/tenants/:id/admin-invite`.
4. Arreglar `ng build` de la landing (presupuesto de `dashboard-preview.scss`; ruta `blog/:slug` sin `getPrerenderParams`).
5. Subir `mobile/pubspec.yaml` antes de desplegar la web; backend y app se despliegan a la vez.
6. Siguiente spec del orden piloto: 004 (cancelación y reembolsos), 005, 006, 007 fase A. Revisar `docs/specs/` antes de numerar una nueva.
7. Menores abiertos: `requireRole` responde `{error:'Forbidden'}` fuera del formato estándar; `details: error.message` filtra mensajes internos en `FirebaseAuthController`; spec 001 (500 en pago sin `eventsKey`, `any` en `verifyWebhookSignature`); 003 (mensajes crudos del backend visibles en reservas/saldo, `catch (_)` sin log en `sendPasswordResetEmail`, restos de la ruta `/ranking` en `app_router.dart` y `role_route_policy.dart`).

## Contexto crítico
- Entorno local: backend `cd backend && npm run dev` (Atlas `tennis_mgmt`, lee `backend/.env`); simulador: abrir `/Applications/Xcode.app/Contents/Applications/DeviceHub.app` y `cd mobile && flutter run -d B574A96E-9F42-4A36-B9B1-12C424C55A40 -t lib/main_dev.dart`; landing `cd landing && npm start`.
- Usuarios de prueba (`Test123!`): `est1/prof1/admin1` (tenant biosalud), `est2/prof2/admin2` (hacienda-el-carmen), `super`, todos `@tennis.test`.
- En Atlas tocar solo `tennis_mgmt`.
- Tests: `cd backend && npm test` (775); `cd mobile && flutter test` (537). El e2e `edge-cases-and-performance.test.ts` es inestable por tiempos; repetir si falla solo.
- `flutter analyze` muestra errores de `mobile/build/ios` (generados) y 52 issues previos en tournaments; ignorar.
- Un hook formatea Dart al editar; formatear solo archivos tocados.
- La vinculación por correo exige `email_verified`; `ensureUser` del mailer invalida usuarios Firebase no verificados.
- `EmailService` existente es SMTP (invitar profesores); el correo de bienvenida usa Firebase.
- `gcloud` requiere `export CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.12`.

## Prompt para la próxima sesión
Lee `AGENTS.md` y este archivo. `main` incluye specs 001, 002, 022 y 003. Responder en español, corto y sencillo; hacer solo lo pedido. No commitear ni desplegar sin pedirlo.
