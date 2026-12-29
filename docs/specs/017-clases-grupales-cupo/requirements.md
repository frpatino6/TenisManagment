# 017 - Clases grupales con cupo y lista de inscritos

Status: Approved
Ola: 5 (despues de tener un club pagando; ver handoff de priorizacion)

## Problema
Existe el tipo `group_class` (`Booking.ts:1`) y `ScheduleType` 'group' (`Schedule.ts:1`), pero no hay cupo maximo, ni lista de inscritos, ni control de que se llene. Verificado: `Schedule` no tiene campo de capacidad.

## Objetivos
- Definir cupo y minimo por clase grupal.
- Inscribir y dar de baja estudiantes respetando el cupo.
- Ver al profesor la lista de inscritos.

## Fuera de alcance
- Pagos por suscripcion mensual.
- Asistencia y notas (spec 019).
- Torneos.

## Criterios de aceptacion
1. WHEN un profesor crea un horario grupal, THE SYSTEM SHALL pedir el cupo maximo.
2. WHEN un estudiante se inscribe y hay lugar, THE SYSTEM SHALL confirmar la inscripcion y cobrar su precio.
3. IF el cupo esta lleno, THEN THE SYSTEM SHALL rechazar la inscripcion y ofrecer la lista de espera (spec 015).
4. WHEN un estudiante cancela, THE SYSTEM SHALL liberar su lugar segun la politica de cancelacion.
5. WHEN el profesor abre una clase, THE SYSTEM SHALL mostrar la lista de inscritos.
6. IF dos estudiantes toman el ultimo lugar a la vez, THEN THE SYSTEM SHALL aceptar solo a uno.

## Decisiones del PO (2026-12-28)
- Si no se llega al mínimo de participantes la clase se cancela sola, con aviso previo al profesor e inscritos (por 006 cuando exista) y devolución a saldo según 004; definir plazo (referencia 24 h antes).
- Precio fijo por clase, dividido entre los asistentes confirmados al momento del cobro (alternativa considerada: precio fijo por persona).
- Se hace después de 015.
