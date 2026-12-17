# Handoff

Actualizado: 2026-12-17 (spec 004 cerrada; antes de empezar la 005)

## Estado
- Mergeadas en `main`: specs 001, 002, 003, 004 (PR #174) y 022, todas en `Done`. PR #175 (pagos online sin credenciales), #176 (build en Render), #177 (app apunta a Render) y #178 (004 `Done`) también. Las demás specs siguen en `Draft`.
- Backend 3.4.1 en `main`, desplegado en Render (confirmado por el dueño). Producción y UAT del móvil apuntan a `https://tenismanagment.onrender.com`.
- Cambio sin commit, no hecho por el agente: `docs/specs/003-limpieza-pantallas-medias/tasks.md` cambia `Status: Approved` por `Status: Done` en la nota inicial (es un error; no incluirlo en PRs).
- El 2026-12-15 el agente empujó `origin/uat` (main mezclado y backend 3.3.1); no se sabe si algo usa esa rama.
- Sin probar: simulador, pago real con Wompi.

## Siguiente: spec 005 (trazabilidad de dinero)
- `docs/specs/005-trazabilidad-de-dinero/`, en `Draft`; no empezar sin `Approved`.
- Resolver antes sus 3 preguntas abiertas con el agente `product-owner`.
- La spec se escribió antes de la 004: actualizar líneas citadas y rutas del estudiante (`/api/student-dashboard/...`); el movimiento `refund` se engancha en `CancelBookingUseCase`.
- Implementar con subagentes, una tarea pequeña por agente, anunciando el costo (haiku para lo simple, sonnet para backend).

## Decisiones vigentes
- Alta simple: elegir un club de la lista une al alumno al instante. Club oculto con "Visible en el directorio"; tope 20 clubes.
- Profesores solo por invitación; correos con Firebase Auth; contraseña mínimo 8 con número; `email_verified` obligatorio al vincular por correo.
- Ranking oculto en el piloto; botones "próximamente" ocultos.
- Cancelación (004): plazo por club 2-72 h (defecto 24), devolución al saldo, profesor/admin devuelven todo, sin multas.
- Dudas de producto: agentes `product-owner`/`ceo`, no al usuario. No mencionar rotación de contraseñas de Atlas.
- Trabajar en el repo principal, sin worktrees. Agentes nuevos (no fork), brief corto con archivos exactos.
- Al mergear una spec, marcarla `Done`. Antes de decir qué sigue, revisar los PR mergeados.
- No pedir al usuario que compruebe cosas; verificarlas uno mismo. Hacer solo lo pedido.
- CodeGraph: usar `codegraph explore` en vez de grep/find.

## Pendientes
1. Spec 005, luego 006 y 007 fase A. Revisar `docs/specs/` antes de numerar una nueva.
2. Probar en simulador los flujos de 002, 022, 003 y 004.
3. Confirmar `FIREBASE_WEB_API_KEY` y `APP_WEB_URL` en Render (sin verificar).
4. Botón de reenviar bienvenida en el panel del dueño (`/Users/fernando/Developer/Apps/admin-environments`) con `POST /api/admin/tenants/:id/admin-invite`.
5. Arreglar `ng build` de la landing (presupuesto de `dashboard-preview.scss`; ruta `blog/:slug` sin `getPrerenderParams`).
6. Subir `mobile/pubspec.yaml` antes de desplegar la web.
7. Menores: `requireRole` responde `{error:'Forbidden'}`; `details: error.message` en `FirebaseAuthController`; 001 (500 en pago sin `eventsKey`, `any` en `verifyWebhookSignature`); 003 (mensajes crudos del backend, `catch (_)` en `sendPasswordResetEmail`, restos de `/ranking`).

## Contexto crítico
- Entorno local: `cd backend && npm run dev` (Atlas `tennis_mgmt`, lee `backend/.env`); simulador: abrir `/Applications/Xcode.app/Contents/Applications/DeviceHub.app` y `cd mobile && flutter run -d B574A96E-9F42-4A36-B9B1-12C424C55A40 -t lib/main_dev.dart`; landing `cd landing && npm start`.
- Usuarios de prueba (`Test123!`): `est1/prof1/admin1` (biosalud), `est2/prof2/admin2` (hacienda-el-carmen), `super`, todos `@tennis.test`.
- En Atlas tocar solo `tennis_mgmt`.
- Render: `backend/.npmrc` (`include=dev`) es necesario para compilar; no quitarlo. Wompi rechaza direcciones de retorno con `localhost`.
- El e2e `edge-cases-and-performance.test.ts` es inestable; repetir si falla solo.
- `flutter analyze` muestra errores de `mobile/build/ios` y avisos previos en tournaments; ignorar.
- Un hook formatea Dart al editar; formatear solo archivos tocados.
- `ensureUser` del mailer invalida usuarios Firebase no verificados. `EmailService` es SMTP (invitar profesores); la bienvenida usa Firebase.
- `gcloud` requiere `export CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.12`.

## Prompt para la próxima sesión
Lee `AGENTS.md` y este archivo. Siguiente: spec 005. Responder en español, corto y sencillo; hacer solo lo pedido. No commitear ni desplegar sin pedirlo.
