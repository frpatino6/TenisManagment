# 012 Planes y suscripción: requirements

Status: Draft (pospuesta hasta tener 3 clubes pagando; decisiones registradas)
Ola: 4. Prioridad: Pospuesta hasta tener 3 clubes pagando (Ronda 2, 8a; con 1 a 3 clubes basta una hoja de cálculo). Antes: Alta. Esfuerzo: L. Depende de: 011.

## Problema
No hay forma de saber si un club está en prueba, pagando o vencido. `TenantModel` solo tiene `isActive` (`backend/src/infrastructure/database/models/TenantModel.ts`). Hoy el cobro a clubes sería manual.

## Aviso del CEO
Construir esto antes de tener 3 clubes es riesgoso (handoff 2026-12-10). Esta spec queda lista pero NO debe implementarse hasta que el dueño decida.

## Decisiones del PO (2026-12-28)
Se mantiene pospuesta hasta tener 3 clubes pagando. Respuestas por defecto adoptadas:
- Precio fijo por club (la cifra la define el dueño tras 5 conversaciones).
- Prueba de 30 días.
- Cobro manual por transferencia.
- 7 días de gracia y luego bloquear solo reservas nuevas con la guardia de 020; nunca borrar datos.

## Nota: suspensión por falta de pago
La suspensión efectiva del club por falta de pago (middleware único que rechaza con 403 en rutas de alumno, profesor y pagos, y tratamiento de reservas futuras y saldos) se implementa en la spec 020-suspension-de-club. Esta spec solo calcula y expone el estado de suscripción; la guardia de reservas descrita abajo es mínima y se reemplaza por la de 020 cuando exista.

## Objetivos (propuesta mínima)
Estado de suscripción por club (prueba, activo, vencido), fecha de vencimiento y registro manual de pago por el dueño.

## Fuera de alcance
Cobro automático con tarjeta, facturación electrónica, planes por funciones, descuentos.

## Criterios de aceptación
- WHEN se crea un club THE SYSTEM SHALL asignarle estado "prueba" con fecha de fin según los días definidos.
- WHEN el dueño registra un pago de suscripción THE SYSTEM SHALL marcar el club como activo, guardar monto, fecha, método y nota, y extender el vencimiento.
- WHEN la fecha de vencimiento pasa (más los días de gracia) THE SYSTEM SHALL marcar el club como vencido.
- WHILE un club está vencido THE SYSTEM SHALL impedir reservas nuevas y SHALL permitir ver datos existentes y cancelar reservas.
- WHEN un club vencido recibe un pago THE SYSTEM SHALL permitir reservas de nuevo sin intervención técnica.
- WHEN faltan 7 días para vencer THE SYSTEM SHALL avisar al administrador del club.
- WHEN el dueño abre el panel THE SYSTEM SHALL mostrar clubes por estado de suscripción.
- WHEN cambia el estado de suscripción THE SYSTEM SHALL registrarlo en la auditoría de 011.
- WHEN pasan 7 días de gracia desde el vencimiento sin pago THE SYSTEM SHALL bloquear reservas nuevas con la guardia de 020 y SHALL conservar todos los datos del club.
