# 015 - Reservas recurrentes y lista de espera

Status: Draft
Ola: 5 (despues de tener un club pagando; ver handoff de priorizacion)

## Problema
Hoy cada reserva es una sola vez. Un alumno que juega todos los martes a las 7 debe reservar cada semana, y si el horario esta lleno no hay forma de que le avisen cuando se libere. Verificado: no existe ningun concepto de recurrencia ni de espera en `backend/src` (busqueda sin resultados); `Booking` es una sola fecha (`backend/src/domain/entities/Booking.ts`).

## Objetivos
- Reservar una serie semanal (hasta N semanas) en un solo paso.
- Cancelar una sola fecha o toda la serie.
- Anotarse en lista de espera de un horario lleno y recibir aviso al liberarse.

## Fuera de alcance
- Recurrencia mensual o con reglas complejas.
- Reserva automatica desde la espera (solo se avisa; el alumno confirma).
- Cobro por suscripcion.

## Criterios de aceptacion
1. WHEN un estudiante elige repetir una reserva semanalmente por N semanas, THE SYSTEM SHALL crear una reserva por cada semana disponible y mostrar cuales fechas no se pudieron crear.
2. WHEN una fecha de la serie ya esta ocupada, THE SYSTEM SHALL omitirla sin cancelar el resto y avisarlo al estudiante.
3. WHEN el estudiante cancela una fecha de la serie, THE SYSTEM SHALL cancelar solo esa fecha y aplicar la politica de cancelacion (spec 004).
4. WHEN el estudiante cancela la serie, THE SYSTEM SHALL cancelar todas las fechas futuras.
5. WHEN un horario esta lleno, THE SYSTEM SHALL permitir anotarse en la lista de espera, una vez por horario y estudiante.
6. WHEN una reserva de ese horario se cancela, THE SYSTEM SHALL avisar al primero de la lista de espera (spec 006) y dar un plazo para reservar.
7. IF el saldo no alcanza para toda la serie, THEN THE SYSTEM SHALL pedir reducir las semanas o recargar saldo.

## Propuesta (no confirmada)
- Maximo 12 semanas por serie.
- Plazo de 30 minutos para confirmar tras el aviso de espera.
- Cada fecha cobra por separado al reservarse (no se cobra toda la serie junta).

## Preguntas abiertas
- Se cobra la serie completa por adelantado o fecha por fecha?
- El plazo y el maximo de semanas son iguales para todos los clubes o configurables?
- Depende de 004 (cancelacion) y 006 (avisos): se construye despues de ambas?
