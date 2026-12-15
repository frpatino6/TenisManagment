# 016 - Jugar con otros (invitar, dividir pago, buscar rival)

Status: Draft
Ola: 5 (despues de tener un club pagando; ver handoff de priorizacion). Prioridad: Pospuesta (Ronda 2, 8c; es L, depende de 004, 005 y 014, y no hay club de pádel que lo pida).

## Problema
El pádel se juega de a cuatro, pero la reserva tiene un solo estudiante (`Booking.studentId`, `backend/src/domain/entities/Booking.ts:6`) y paga todo el. No hay forma de invitar companeros ni de dividir el costo.

## Objetivos
- Invitar a otros jugadores a una reserva de cancha.
- Dividir el pago entre los jugadores.
- Publicar una reserva abierta para buscar rival.

## Fuera de alcance
- Chat nuevo.
- Ranking por partidos (spec 009).
- Pagos con tarjeta de cada invitado fuera del saldo.

## Criterios de aceptacion
1. WHEN un estudiante reserva una cancha, THE SYSTEM SHALL permitirle invitar hasta 3 jugadores del mismo club.
2. WHEN un invitado acepta, THE SYSTEM SHALL sumarlo a la reserva y cobrarle su parte del saldo.
3. IF un invitado no acepta antes del plazo, THEN THE SYSTEM SHALL liberar su lugar y devolver al organizador la opcion de pagar esa parte o abrirla.
4. WHEN el organizador marca la reserva como abierta, THE SYSTEM SHALL mostrarla a otros estudiantes del club con los lugares libres.
5. WHEN la reserva se cancela, THE SYSTEM SHALL devolver a cada jugador su parte segun la politica de cancelacion (spec 004).
6. IF un jugador no tiene saldo suficiente, THEN THE SYSTEM SHALL impedir que acepte y mostrar cuanto falta.

## Propuesta (no confirmada)
- Reparto en partes iguales, el resto del redondeo lo asume el organizador.
- Plazo de aceptacion: 12 horas o hasta 2 horas antes de la reserva, lo que ocurra primero.
- Se paga al aceptar (no se retiene saldo antes).

## Respuesta por defecto (Propuesta, pendiente de confirmar por el dueño; supuesto, por verificar con clubes de pádel)
Cada jugador paga su parte al aceptar; la cancha se confirma al llegar al mínimo de jugadores; si no llega en el plazo, se devuelve a saldo. Sigue pospuesta.

## Preguntas abiertas
- El organizador paga todo y luego recupera, o cada uno paga su parte al aceptar?
- Hay minimo de jugadores para confirmar la cancha?
- Se necesita validar con clubes de pádel antes de construir (handoff de priorizacion)?

## Criterio adicional
7. IF la reserva no llega al mínimo de jugadores dentro del plazo, THEN THE SYSTEM SHALL cancelarla y devolver a saldo la parte de cada jugador que ya pagó.
