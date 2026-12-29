# 019 - Mejoras para el estudiante (calificar, recibos, reprogramar, borrar cuenta)

Status: Approved
Ola: 5 (despues de tener un club pagando; ver handoff de priorizacion)

## Problema
El estudiante no puede calificar al profesor (solo se lee `rating`, sin forma de escribirlo: `StudentDashboardController.ts:396,428`), no tiene recibos, no puede mover una reserva sin cancelar y crear otra, ni borrar su cuenta (no existe flujo de borrado en el codigo).

## Objetivos
- Calificar al profesor tras una clase completada.
- Descargar recibo de un pago.
- Reprogramar una reserva respetando la politica.
- Borrar su cuenta y datos personales.

## Fuera de alcance
- Resenas publicas con texto libre moderado.
- Facturacion fiscal oficial.
- Reprogramar series completas.

## Criterios de aceptacion
1. WHEN una clase queda completada, THE SYSTEM SHALL permitir al estudiante calificarla de 1 a 5 una sola vez.
2. WHEN se califica, THE SYSTEM SHALL actualizar el promedio del profesor.
3. WHEN el estudiante abre un pago realizado, THE SYSTEM SHALL ofrecer un recibo con fecha, monto, concepto y club.
4. WHEN el estudiante reprograma dentro del plazo de la politica de cancelacion, THE SYSTEM SHALL mover la reserva sin cobro extra si el nuevo horario tiene el mismo precio.
5. IF el nuevo horario esta ocupado o fuera de plazo, THEN THE SYSTEM SHALL rechazar el cambio y mantener la reserva original.
6. WHEN el estudiante solicita borrar su cuenta, THE SYSTEM SHALL pedir confirmacion, anonimizar sus datos personales y conservar los registros de dinero sin datos identificables.
7. IF el estudiante tiene saldo o reservas futuras, THEN THE SYSTEM SHALL avisar y pedir resolverlos antes de borrar.

## Decisiones del PO (2026-12-28)
- Retención de datos de pago según lo definido en 021 (se conservan anonimizados; plazo exacto a validar con contador).
- El profesor ve solo el promedio de calificaciones del alumno, no las calificaciones individuales.
- La app no se publica en tiendas de inmediato; borrar cuenta se prioriza junto con 021 (obligatorio antes de tiendas).
- Reprogramar ya existe del lado admin (`PATCH /tenant/bookings/:id/reschedule`) pero falta el flujo del estudiante.
