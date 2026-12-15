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
