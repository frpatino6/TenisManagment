# 017 - Clases grupales con cupo y lista de inscritos

Status: Draft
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

## Propuesta (no confirmada)
- Si el profesor baja el cupo por debajo de los inscritos, se bloquea el cambio.
- Minimo de participantes solo informativo en esta version.

## Preguntas abiertas
- Si no se llega al minimo, la clase se cancela sola?
- El precio es por persona o por clase completa?
- Se combina con 015 en la misma entrega?
