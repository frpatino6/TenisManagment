# 018 - Rol de recepcion

Status: Draft (pospuesta; el club piloto no la necesita; decisiones registradas)
Ola: 5 (despues de tener un club pagando; ver handoff de priorizacion)

## Problema
Los roles actuales son super_admin, tenant_admin, professor y student (`backend/src/infrastructure/database/models/AuthUserModel.ts:22`). Quien atiende el mostrador del club necesita reservar, cobrar a mano y ver la agenda, pero hoy tendria que usar la cuenta del administrador con acceso total (configuracion, precios, profesores).

## Objetivos
- Un rol con permisos limitados a la operacion diaria.
- El administrador crea y desactiva cuentas de recepcion.

## Fuera de alcance
- Permisos configurables por pantalla (constructor de roles).
- Varios niveles de administrador.
- Acceso a finanzas globales.

## Criterios de aceptacion
1. WHEN el administrador invita a una persona como recepcion, THE SYSTEM SHALL crear una cuenta con rol recepcion asociada solo a ese club.
2. WHEN recepcion inicia sesion, THE SYSTEM SHALL mostrar solo agenda, reservas, cobro manual y bloqueo de canchas.
3. IF recepcion intenta entrar a configuracion, precios, profesores o reportes financieros, THEN THE SYSTEM SHALL responder 403 y no mostrar esas pantallas.
4. WHEN recepcion registra un cobro manual, THE SYSTEM SHALL guardar quien lo hizo en el historial de dinero (spec 005).
5. WHEN el administrador desactiva la cuenta, THE SYSTEM SHALL cerrar su acceso de inmediato.

## Decisiones del PO (2026-12-28)
- Recepción no puede cancelar con devolución de dinero (la devolución queda para admin; si se construye, solo cancela sin devolución).
- Solo ve datos de contacto de alumnos de las clases que tiene asignadas, no de todos.
- Se mantiene pospuesta: el club piloto no la necesita (decisión 7).
