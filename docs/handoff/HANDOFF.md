# Handoff

Actualizado: 2026-12-17 (spec 005 cerrada y desplegada; zona horaria corregida)

## Estado
- En `main` y en `Done`: specs 001, 002, 003, 004, 005 y 022. Las demás siguen en `Draft`. PR mergeados hasta #184.
- Versiones: backend 3.5.2 (Render despliega solo al mergear en `main`; `/health` no muestra versión) y web 3.1.1 publicada en Firebase Hosting.
- Saldos iniciales: ejecutado `npm run balance:opening -- --apply` en `tennis_mgmt` (0 descuadrados, todos en 0).
- `main` se reescribió el 2026-12-17 para quitar `Co-Authored-By` de 8 commits. Otras copias del repo deben hacer `git reset --hard origin/main` (borra lo no subido).
- Tests de integración en `mobile/integration_test/`: `booking_flow_test`, `004_cancellation_refund_test`, `005_money_traceability_test` (helpers en `helpers/`). Pasaron en el simulador contra producción; 004 no se volvió a ejecutar tras mover utilidades a `helpers/`.
- Sin probar: arreglo de zona horaria en la app/simulador, tarjeta de profesor favorito y grilla de canchas del admin; pago real con Wompi.

Ejecutar un test (deja datos de prueba en biosalud):
`cd mobile && flutter test integration_test/<archivo> -d B574A96E-9F42-4A36-B9B1-12C424C55A40 --dart-define=TEST_USER_PASSWORD='Test123!'`

## Siguiente: spec 006 (avisos y recordatorios)
- `docs/specs/006-avisos-y-recordatorios/`, en `Draft`; no empezar sin `Approved`. Resolver antes sus decisiones pendientes.
- Después, 007 (gestión de canchas) fase A.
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
- Los e2e del backend fallan al azar en paralelo; usar `npx jest --runInBand`.
- `flutter analyze` muestra errores de `mobile/build/ios` y avisos previos; ignorar. Los dos avisos de nombre de archivo de los tests 004/005 son esperados.
- Un hook formatea Dart al editar; formatear solo archivos tocados.
- `ensureUser` del mailer invalida usuarios Firebase no verificados. `EmailService` es SMTP (invitar profesores); la bienvenida usa Firebase.
- `gcloud` requiere `export CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.12`.

## Prompt para la próxima sesión
Lee `AGENTS.md` y este archivo. Siguiente: spec 006. Responder en español, corto y sencillo; hacer solo lo pedido. No commitear ni desplegar sin pedirlo.
