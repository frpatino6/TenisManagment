# 008 Cobros online de autoservicio (Wompi)

Status: Approved
Prioridad: Alta en el informe; el CEO recomienda POSPONER (el equipo configura Wompi a mano para el piloto). Esfuerzo M.

## Problema
La configuración de Wompi vive en `tenant.settings.payments.wompi` (pubKey, eventsKey, integrityKey, isTest; `TenantModel.ts:28-33`). Corrección verificada: no hay pantalla en ninguna app, pero sí se pueden escribir por API mandando `config.payments.wompi` en `PUT /api/tenant/me` (admin del club, `routes/tenant.ts:31`, `TenantAdminController.ts:100-110`) y `PUT /api/admin/tenants/:id` (super admin, `routes/admin.ts:29`, `SuperAdminController.ts:182`). Ninguno valida el contenido (`req.body.config` se pasa tal cual) y `integrityKey`/`eventsKey` se guardan y se devuelven en claro. Además `routes/test.ts:9` (`simulate-wompi-payment`) debe revisarse en 001.

## Objetivos
Que el administrador conecte su cuenta de cobro desde la app, sin ayuda técnica y sin exponer secretos.

## Fuera de alcance
Stripe, reembolsos a tarjeta, comisiones de la plataforma.

## Criterios de aceptación
1. WHEN el administrador guarda llaves de Wompi válidas, THE SYSTEM SHALL guardarlas cifradas y confirmar que el cobro online quedó configurado.
2. WHEN el administrador consulta la configuración, THE SYSTEM SHALL mostrar solo si está configurada y el modo (prueba o real), nunca las llaves completas.
3. WHEN las llaves son inválidas o incompletas, THE SYSTEM SHALL rechazar con mensaje en lenguaje simple.
4. WHEN el administrador activa el cobro online sin configuración completa, THE SYSTEM SHALL impedirlo.
5. WHEN el administrador cambia las llaves, THE SYSTEM SHALL registrar quién y cuándo (sin guardar el valor).
6. WHEN el cobro online está desactivado, THE SYSTEM SHALL ocultar el pago con tarjeta al estudiante.

7. WHEN `PUT /api/tenant/me` o `PUT /api/admin/tenants/:id` reciben `config.payments.wompi`, THE SYSTEM SHALL validarlo con Zod (formato de `pubKey`, `integrityKey`, `eventsKey`, `isTest` booleano) y rechazar con 400 si es inválido.
8. WHEN cualquier endpoint devuelve un tenant (`GET/PUT /api/tenant/me`, `/api/admin/tenants*`, login, config pública), THE SYSTEM SHALL omitir `integrityKey` y `eventsKey` y devolver solo `configured` e `isTest` (la `pubKey` es pública).
9. WHEN se persisten `integrityKey` o `eventsKey`, THE SYSTEM SHALL guardarlas cifradas y descifrarlas solo en el adaptador de Wompi y la verificación del webhook.
10. WHEN una actualización de config llega sin llaves nuevas, THE SYSTEM SHALL conservar las existentes sin sobrescribirlas con valores enmascarados.

11. WHEN un club con Wompi activo no tiene `eventsKey` al desplegarse el rechazo de avisos sin firma (001), THE SYSTEM SHALL marcar su cobro online como "pendiente de configurar", ocultar el pago con tarjeta y permitir pago manual.

## Nota de migración de clave Wompi (propuesta, pendiente de confirmar por el dueño)
(a) Consulta de solo lectura para contar clubes con Wompi activo y sin `eventsKey`; (b) pedirles la clave y cargarla a mano; (c) desplegar el rechazo de avisos sin firma (001); (d) los que sigan sin clave quedan en "cobro online pendiente de configurar" y usan pago manual. Pagos online a medias se concilian a mano consultando a Wompi. Supuesto, por verificar: en producción hay 0 o 1 clubes con cobros reales.

## Dependencias
Depende de 001 (firma del webhook obligatoria). No activar autoservicio antes.

## Preguntas abiertas
- Propuesta: posponer hasta que un club lo exija. Confirmar.
- Propuesta: cifrar `integrityKey` y `eventsKey` en reposo (hoy en texto plano en el esquema). Confirmar clave y rotación (acción manual del dueño).
- ¿Un club puede usar la cuenta de la plataforma al inicio (piloto) o siempre la suya?
