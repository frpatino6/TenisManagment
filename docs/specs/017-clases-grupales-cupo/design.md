# 017 - Diseno

Status: Approved
Dependencias: 004, 015 (espera)

- Modelo: `Schedule` gana `capacity`, `minParticipants` (opcional) y `enrolledCount`; inscripciones siguen siendo `Booking` tipo group_class con `scheduleId`. Indice por scheduleId+status.
- Capas: caso `EnrollInGroupClass` con incremento atomico condicional (`enrolledCount < capacity`) para evitar sobrecupo.
- API (propuesta): extender creacion de horario con capacity; GET /professor/schedules/:id/enrollments.
- Seguridad: el profesor solo ve inscritos de sus horarios; datos del alumno limitados (nombre, contacto necesario).
- Pruebas: concurrencia del ultimo cupo, cancelacion que libera lugar, cupo menor a inscritos al editar.

Nota: todo lo marcado como propuesta o API propuesta queda sujeto a aprobacion del dueno.
