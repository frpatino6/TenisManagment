# 008 Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Done`. Rama propia desde `main` actualizado: `feature/008-cobros-online-autoservicio` (o `fix/008-cobros-online-autoservicio`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Done. Rama: `feature/008-cobros-online-autoservicio`. Dependencia 001 en Done. Acción manual del dueño (tarea 6) pendiente de ejecutar tras el deploy.

## Modelos (OpenCode)

Referencias exactas para `model` en subagentes/sesiones. Precios por millón de tokens (entrada/salida):

- Free: `opencode/deepseek-v4.1-flash-free` ($0/$0).
- Suscripción (OpenCode Go): `opencode-go/deepseek-v4.1-flash` ($0.15/$0.60), `opencode-go/gpt-6-luna` ($0.10/$0.50), `opencode-go/qwen3.8-flash` ($0.15/$0.47). `opencode-go/deepseek-v4-pro` está bloqueado por región (host fuera de Europa/EE. UU.).

Criterio: `opencode-go/deepseek-v4.1-flash` para todo el código y las revisiones; free solo para tareas mecánicas y bien acotadas (tests, docs).

## Recomendación de ejecución

No hacer toda la spec con un único agente. Agrupar en 3 bloques:

1. Backend (tareas 1, 2, 3a, 3b, 6b): un solo orquestador con `opencode-go/deepseek-v4.1-flash`, porque comparten `TenantService.ts`, `TenantModel.ts`, controladores y tests. Evita 5 agentes releyendo el mismo código.
2. Flutter (tareas 4 y 5): `deepseek-v4.1-flash` implementa y `deepseek-v4.1-flash-free` escribe los tests.
3. Revisión (tareas 7 y 8): agentes separados con `deepseek-v4-pro`.

Tarea 2 puede ir con `gpt-6-luna` (o free) si el orquestador ya tiene el contexto; no hace falta agente aparte.

## Tareas

### Fase backend

1. **db-schema-designer** — Modelo `opencode-go/deepseek-v4.1-flash`.
   - Decidir formato cifrado y campos nuevos en `backend/src/infrastructure/database/models/TenantModel.ts`: `settings.payments.wompi` (`pubKey`, `integrityKey`, `eventsKey`, `isTest`) con `integrityKey`/`eventsKey` cifradas, y auditoría de cambios (`payments.updatedAt`, `payments.updatedBy`; sin guardar el valor de las llaves). Alternativa válida: colección separada `TenantPaymentSecret`; si se elige, justificarlo en `design.md`.
   - Añadir `PAYMENT_SECRETS_KEY` a `backend/src/infrastructure/config/index.ts` (Zod, 32 bytes en hex/base64, obligatoria solo si hay llaves cifradas; el arranque no falla si no está en desarrollo).
   - Done: `design.md` actualizado con esquema final y `cd backend && npx tsc --noEmit` limpio.

2. **api-contract-writer** — Modelo `opencode-go/gpt-6-luna` (o free si el orquestador ya tiene contexto).
   - Esquemas Zod en `backend/src/application/validation/` (o junto a los controladores si ya existe esa convención) para `PUT /api/tenant/payment-settings` y para `config.payments.wompi` dentro de `PUT /api/tenant/me` y `PUT /api/admin/tenants/:id`: `pubKey`/`integrityKey`/`eventsKey` con formato Wompi (prefijo `pub_test_`/`pub_prod_`, `prv_test_`/`prv_prod_`, `prod_`/`test_` o el formato real verificado), `isTest` booleano, `enableOnlinePayments` booleano; rechazar 400 con mensaje en español simple.
   - Contrato de `GET/PUT /api/tenant/payment-settings` (solo `tenant_admin`): request nunca devuelve llaves completas; response solo `{ configured, isTest, enabled, status }`, donde `status` es `'ready' | 'pending_configuration' | 'disabled'`.
   - Regla de merge: si un PUT trae `wompi` sin `integrityKey`/`eventsKey` (o con valor enmascarado `••••`), conservar la llave existente.
   - Done: contrato documentado en `design.md` con ejemplos de request/response y errores.

3a. **backend-implementer** — Servicio de cifrado — Modelo `opencode-go/deepseek-v4.1-flash`.
   - Nuevo `backend/src/infrastructure/services/SecretCipher.ts` con AES-256-GCM (`createCipheriv`/`createDecipheriv`, IV aleatorio 12 bytes, tag incluido, formato `v1:iv:tag:ciphertext`), clave desde `config.payments.secretsKey`; lanza error propio si falta clave o el texto está corrupto. Sin logs del valor.
   - Tests en `backend/src/__tests__/unit/SecretCipher.test.ts`: round-trip, IV distinto por cifrado, fallo con clave incorrecta y con dato corrupto.
   - Done: `npx tsc --noEmit && npm run lint && npm test -- SecretCipher` verdes.

3b. **backend-implementer** — Caso de uso, rutas y mappers — Modelo `opencode-go/deepseek-v4.1-flash`.
   - Caso de uso `UpdateTenantPaymentSettings` y `GetTenantPaymentStatus` en `backend/src/application/use-cases/`; cifrar `integrityKey`/`eventsKey` antes de persistir y descifrar solo en `WompiAdapter` (`infrastructure/services/payment/adapters/WompiAdapter.ts`) y en la verificación del webhook (`PaymentController.ts`), nunca en respuestas HTTP.
   - `PUT /api/tenant/me` (`TenantAdminController.updateTenantConfig`) y `PUT /api/admin/tenants/:id` (`SuperAdminController.updateTenant`) dejan de copiar `req.body.config` y pasan `config.payments` por el caso de uso; registrar auditoría con `updatedBy` y fecha; conservar llaves existentes si el request no las trae (revisar `mergeTenantConfig` en `TenantService.ts`).
   - Nueva ruta `GET/PUT /api/tenant/payment-settings` en `backend/src/presentation/routes/tenant.ts` con `requireRole('tenant_admin')` y `extractTenantId`/`requireTenantAccess`; añadir a `TenantAdminController` los handlers.
   - Mapper único de tenant que elimina `integrityKey`/`eventsKey` de toda respuesta; `presentation/jsonReplacer.ts` ya oculta `eventsKey`/`integrityKey` pero no `pubKey`; revisar que login/config pública/listados no filtren secretos y que `pubKey` sí pueda mostrarse.
   - Tests unitarios nuevos: `backend/src/__tests__/unit/payment-settings.test.ts` (400 por llave inválida en ambos PUT, respuesta sin secretos, valor cifrado en DB, update sin llaves conserva las existentes, 403 para no admin, 401 sin auth) y ampliar `backend/src/__tests__/unit/wompi-webhook-signature.test.ts` / `onlinePayments.test.ts` para descifrado.
   - Done: `npx tsc --noEmit && npm run lint && npm test` verdes; sin `any` nuevos; sin secretos en logs.

### Fase Flutter

4. **flutter-implementer** — Pantalla de configuración de cobros — Modelo `opencode-go/deepseek-v4.1-flash`.
   - Nueva pantalla en `mobile/lib/features/tenant_admin/presentation/screens/tenant_payment_settings_screen.dart` accesible desde `tenant_config_screen.dart` o el menú de admin.
   - Formulario: `pubKey`, `integrityKey`, `eventsKey`, `isTest`, interruptor `enableOnlinePayments`; llaves guardadas se muestran enmascaradas y solo se envían si el usuario las cambia; estado `ready`/`pending_configuration`/`disabled`; errores 400 en lenguaje simple.
   - Nuevos métodos en `tenant_admin_repository.dart` / `tenant_admin_repository_impl.dart` y provider en `presentation/providers/tenant_admin_provider.dart`; modelos en `domain/models/` (sin incluir secretos en `toString`).
   - Ocultar la opción de pago con tarjeta en el checkout del estudiante cuando `status != ready` (verificar dónde se pinta hoy `enableOnlinePayments`).
   - Done: `cd mobile && flutter analyze && dart format --set-exit-if-changed lib` sin issues.

5. **flutter-test-generator** — Modelo `opencode/deepseek-v4.1-flash-free`.
   - Tests en `mobile/test/features/tenant_admin/` espejando la estructura: provider (carga, guardado con llaves enmascaradas, error 400) y widget de la pantalla (campos obligatorios, interruptor bloqueado sin config, estado pendiente).
   - Done: `cd mobile && flutter test test/features/tenant_admin` verdes.

### Manual y cierre

6. **Usuario (manual)** — Sin modelo.
   - **Cuándo**: solo después de que tareas 7 y 8 queden sin bloqueantes y el PR esté mergeado/desplegado en Render.
   - **Paso 1 — Generar la clave**: ejecutar `openssl rand -hex 32` (64 caracteres hex = 32 bytes) y guardarla en el gestor de contraseñas como `PAYMENT_SECRETS_KEY` de producción. No cambiarla después sin un script de rotación (hoy no existe; cambiar la clave deja las llaves guardadas ilegibles).
   - **Paso 2 — Cargar la variable en Render**: Render → servicio backend → Environment → añadir `PAYMENT_SECRETS_KEY=<clave>` → guardar y esperar el redeploy. Verificar `GET https://tenismanagment.onrender.com/health` en 200.
   - **Paso 3 — Inventario (solo lectura)**: desde local, con la URI de producción, ejecutar el ensayo sin escribir:
     `cd backend && PAYMENT_SECRETS_KEY=<clave> MONGO_URI="<uri-prod>" npx tsx scripts/migrate-payment-secrets.ts --dry-run`
     Anotar `scanned`, `migrated` y `alreadyEncrypted` del JSON. No imprime llaves.
   - **Paso 4 — Migrar llaves existentes**: ejecutar el mismo comando sin `--dry-run`. Debe terminar con `migrated` igual al ensayo y sin errores. Repetir el `--dry-run`: debe dar `migrated: 0` y `alreadyEncrypted` mayor que 0.
   - **Paso 5 — Clubes sin `eventsKey`**: listar los clubes con `config.payments.enableOnlinePayments: true` y sin `eventsKey` (consulta `mongosh` o pedírsela a un agente). Pedir la `eventsKey` a cada club y cargarla desde el panel del club → Cobros; si no la tienen, dejarlos así: quedan en `pending_configuration` (tarjeta oculta, pago manual permitido).
   - **Paso 6 — Verificación**: entrar como admin de un club configurado → panel → Cobros; debe mostrar estado listo y `GET /api/tenant/payment-settings` debe responder `{ configured: true, isTest, enabled, status: "ready" }` sin llaves. En la app del estudiante debe reaparecer el pago con tarjeta solo en ese club.
   - Done: variable en Render, migración ejecutada (`migrated: 0` en el segundo ensayo), lista de clubes sin `eventsKey` revisada y cobro con tarjeta visible en un club configurado.

6b. **backend-implementer** — Estado "pendiente de configurar" — Modelo `opencode-go/deepseek-v4.1-flash`.
   - Revisar lo ya existente en `application/services/onlinePayments.ts` y `presentation/jsonReplacer.ts`: club con `enableOnlinePayments` y `pubKey` pero sin `eventsKey` debe quedar `onlinePaymentsStatus: 'pending_configuration'`, ocultar tarjeta y permitir pago manual. Ajustar para llaves cifradas (no comparar texto cifrado contra vacío) y cubrir con test en `backend/src/__tests__/unit/onlinePayments.test.ts`.
   - Done: test unit del estado y de pago manual disponible; `tsc`, lint y tests verdes.

7. **security-auditor** — Modelo `opencode-go/deepseek-v4.1-flash`.
   - Revisar solo el diff del PR: cifrado AES-GCM (IV, tag, rotación, clave por entorno), que ninguna respuesta/serializer/log exponga `integrityKey`/`eventsKey`, que ambos PUT validen con Zod y filtren por tenant, que `payment-settings` exija rol admin, que un club no pueda leer llaves de otro, que el script de migración no imprima secretos.
   - Done: hallazgos bloqueantes o "sin bloqueantes" por escrito.

8. **code-reviewer** — Modelo `opencode-go/deepseek-v4.1-flash`.
   - Revisar el PR completo contra criterios de aceptación de `requirements.md` (1-11), regresiones en reservas/pagos/Wompi y consistencia con arquitectura hexagonal y estilo del repo.
   - Done: "sin bloqueantes" o lista de bloqueantes; el dueño hace el merge.

## Comandos de verificación final

- Backend: `cd backend && npx tsc --noEmit && npm run lint && npm test`
- Mobile: `cd mobile && flutter analyze && dart format --set-exit-if-changed lib && flutter test test/features/tenant_admin`
