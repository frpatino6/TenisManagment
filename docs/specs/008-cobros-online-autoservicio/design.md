# 008 Diseño

Status: Draft

## Estado actual (verificado)
- Modelo: `TenantModel.ts:25-36, 80-87`, llaves en texto plano.
- Uso: `application/controllers/PaymentController.ts` (webhook `wompiWebhook`, línea 143; adaptador `WompiAdapter`).
- Config global: `infrastructure/config/index.ts:28,75` solo la URL de checkout.

## Hallazgo verificado: rutas existentes
Los dos PUT (`tenant.ts:31`, `admin.ts:29`) deben pasar `config.payments` por el mismo caso de uso `UpdateTenantPaymentSettings` (validación Zod + cifrado) o ignorar ese bloque; no pueden seguir copiando `req.body.config`. Todos los serializadores de tenant pasan por un mapper que elimina secretos. Migración: script manual para cifrar llaves en claro existentes (dueño).

## Capas
- Infra: servicio de cifrado de secretos (clave en variable de entorno, acción del dueño). Migración de llaves existentes: script, manual del dueño.
- Aplicación: caso de uso `UpdateTenantPaymentSettings` y `GetTenantPaymentStatus`. Validación opcional de llaves llamando a Wompi (Propuesta: solo formato en v1).
- Presentación: `PUT/GET /api/tenant/payment-settings` (solo administrador). Respuesta nunca incluye llaves.
- Mobile: pantalla en `features/tenant_admin` (formulario, estado, interruptor).

## Seguridad
- Secretos solo por entorno/cifrado; no loguear llaves; auditoría de cambios.
- Rol administrador del tenant; filtrar por `tenantId`.

## Pruebas
Unit: Zod rechaza llaves mal formadas en ambos PUT, ninguna respuesta de tenant contiene `integrityKey`/`eventsKey`, el valor en base está cifrado, update sin llaves conserva las existentes, validación, cifrado/descifrado, que la respuesta no filtre llaves, permisos. Mobile: provider y formulario.

## Diseño final implementado (backend)

### Esquema elegido
Se mantienen las llaves en `tenant.config.payments.wompi` (sin colección separada) con:
- `pubKey`: texto plano (pública).
- `integrityKey` / `eventsKey`: cifradas con AES-256-GCM, formato `v1:<iv_base64>:<tag_base64>:<ciphertext_base64>`, IV aleatorio de 12 bytes y tag de 16 bytes.
- `isTest`: booleano.
- Auditoría en `tenant.config.payments`: `updatedAt` (Date) y `updatedBy` (id del actor); además se registra `AuditLog` con acción `tenant.payment_settings_updated` y solo nombres de campos cambiados/estado, nunca valores.
- Clave de cifrado: `PAYMENT_SECRETS_KEY` (32 bytes en hex de 64 caracteres, base64 o 32 bytes utf8). Opcional en configuración para no romper arranque en desarrollo; `SecretCipher` lanza `MissingSecretsKeyError` solo al cifrar/descifrar sin clave. Migración de llaves en claro: `backend/scripts/migrate-payment-secrets.ts` (soporta `--dry-run`, no imprime secretos).

### Servicio y casos de uso
- `infrastructure/services/SecretCipher.ts`: `encrypt`/`decrypt`/`isEncrypted`; errores propios `MissingSecretsKeyError`, `InvalidSecretsKeyError`, `SecretDecryptionError`.
- `application/use-cases/paymentSettings.ts`: `UpdateTenantPaymentSettings` (valida, conserva llaves existentes si faltan o vienen enmascaradas `••••`, cifra nuevas llaves, impide activar sin las tres llaves, audita) y `GetTenantPaymentStatus`.
- `application/mappers/tenantResponse.ts`: mapper único de respuesta; en `payments.wompi` devuelve `{ pubKey, isTest, configured }`, añade `onlinePaymentsStatus` y elimina `integrityKey`/`eventsKey`. `presentation/jsonReplacer.ts` sigue eliminando secretos como segunda barrera.
- Descifrado solo en `WompiAdapter` y en la verificación del webhook que delega en él; `TestController` de desarrollo descifra para simular la firma. No se loguean valores. Lectura de llaves en claro legacy en el adaptador solo como compatibilidad durante la migración; al guardar se persisten cifradas.

### Contrato HTTP
`GET /api/tenant/payment-settings` (solo `tenant_admin`, requiere `X-Tenant-ID` del club propio):
```json
{ "configured": true, "isTest": true, "enabled": true, "status": "ready" }
```
`status`: `ready` (activado y con pubKey/integrityKey/eventsKey), `pending_configuration` (activado pero incompleto; pago con tarjeta oculto y pago manual permitido) o `disabled`.

`PUT /api/tenant/payment-settings` request (llaves omitidas, vacías o enmascaradas conservan las guardadas):
```json
{
  "pubKey": "pub_test_...",
  "integrityKey": "test_integrity_...",
  "eventsKey": "test_events_...",
  "isTest": true,
  "enableOnlinePayments": true
}
```
Respuesta 200: mismo objeto de estado; nunca devuelve llaves. Errores:
- 400 `{ "success": false, "message": "La llave de integridad de Wompi no es válida..." }` por formato inválido, o por activar sin las tres llaves: "Para activar el cobro online debes guardar las tres llaves de Wompi: pública, integridad y eventos."
- 401 sin autenticación; 403 para rol distinto de `tenant_admin` o club ajeno; 404 club inexistente.

`PUT /api/tenant/me` y `PUT /api/admin/tenants/:id` aceptan `config.payments` con el mismo esquema Zod (`TenantPaymentsInputSchema`), la validan (400 con mensaje en español si es inválida), extraen `payments` para pasarlo por `UpdateTenantPaymentSettings` y responden `config` saneada por el mapper (`wompi: { pubKey, isTest, configured }`, sin `integrityKey`/`eventsKey`).

### Estado pendiente de configurar
`getOnlinePaymentsStatus`/`isOnlinePaymentsActive` consideran activo solo si hay flag, proveedor Wompi y las tres llaves no vacías (sin descifrar); con flag y pubKey sin eventsKey/integrityKey queda `pending_configuration`. `PaymentController.initPayment` rechaza con 403 y el checkout oculta tarjeta; el pago manual sigue disponible.
