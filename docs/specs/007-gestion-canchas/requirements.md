# 007 Gestión de canchas

Status: Approved
Prioridad: Alta (parte mínima = Fase A del piloto). Esfuerzo total L; mínimo M.

## Problema
- El administrador puede borrar una cancha aunque tenga reservas (`backend/src/application/controllers/TenantAdminController.ts:1090`, `findOneAndDelete` sin chequeo; ruta `presentation/routes/tenant.ts:45`).
- Solo existe `isActive` (CourtModel.ts) pero no hay bloqueo por fechas (mantenimiento, lluvia, evento).
- El administrador no puede reservar por un estudiante desde su panel; hay vista de calendario de reservas (`TenantAdminController.ts:1669`) pero no por cancha.

## Objetivos
1. No perder historial al quitar una cancha.
2. Bloquear una cancha en un rango de fechas y horas.
3. Reservar desde el administrador a nombre de un estudiante.
4. (Después) Calendario con una columna por cancha.

## Fuera de alcance
Reservas recurrentes, lista de espera, precios por deporte (014), rol recepción (018).

## Fases (según priorización del CEO)
- Fase A (mínimo): criterios 1 a 3 y 5 a 7.
- Fase B (después de tener club pagando): criterio 4.

## Criterios de aceptación
1. WHEN el administrador elimina una cancha con reservas pendientes, confirmadas o futuras, THE SYSTEM SHALL rechazar la acción con mensaje claro y ofrecer desactivarla.
2. WHEN el administrador elimina una cancha sin reservas, THE SYSTEM SHALL permitirlo.
3. WHEN el administrador crea un bloqueo (cancha, inicio, fin, motivo), THE SYSTEM SHALL impedir nuevas reservas en ese rango.
4. WHEN ya existen reservas dentro del rango a bloquear, THE SYSTEM SHALL avisar cuáles son y no crear el bloqueo hasta que el administrador las cancele (Propuesta).
5. WHEN el administrador reserva a nombre de un estudiante, THE SYSTEM SHALL aplicar las mismas reglas de conflicto, bloqueo y precio que una reserva normal.
6. WHEN el administrador reserva y el estudiante no tiene saldo, THE SYSTEM SHALL permitir registrar el pago manual (método y nota, spec 005) en vez de exigir saldo.
7. WHEN dos personas intentan reservar la misma cancha y hora a la vez, THE SYSTEM SHALL aceptar solo una.
7b. WHEN dos peticiones simultáneas reservan la misma cancha con franjas que se solapan (estudiante o administrador), THE SYSTEM SHALL crear una sola reserva y responder 409 a la otra, sin depender del chequeo previo en `isCourtAvailable`.
7c. WHEN dos estudiantes reservan a la vez el mismo horario de clase (`Schedule`), THE SYSTEM SHALL marcar el horario como tomado de forma atómica y aceptar solo uno.
8. (Fase B) WHEN el administrador abre el calendario del día, THE SYSTEM SHALL mostrar una columna por cancha con reservas y bloqueos.

## Decisiones
- Las canchas con precio 0 son válidas (`CourtModel` `min: 0`) y se reservan gratis: la reserva se crea con precio 0, sin tocar el saldo ni exigir pago.
- El precio de una reserva nunca viene del cliente: se recalcula en el servidor (clase: centro > profesor > base; cancha: precio por hora x duración), también en la reserva automática tras un pago Wompi, donde un monto pagado menor al precio no crea la reserva.

## Preguntas abiertas
- Propuesta: rechazar el borrado si hay reservas FUTURAS no canceladas; el historial pasado no bloquea (la cancha se desactiva en lugar de borrarse). Confirmar con el dueño.
- Propuesta: bloquear NO cancela reservas automáticamente. Confirmar.
- Verificado: la doble reserva es posible. `BookingModel.ts:77-88` y `ScheduleModel.ts:39-42` solo tienen índices no únicos; `BookingService.ts:40-130` (`isCourtAvailable`) busca choques y luego se crea la reserva (`BookingModel.create` ~395) sin transacción ni operación atómica. Para clases, `ScheduleModel.findById` + `if (!schedule.isAvailable)` (~340) y luego `schedule.isAvailable=false; save()` (~359-362). Dos peticiones simultáneas pasan ambas la comprobación. Decisión de mecanismo (índice único parcial por franja vs. transacción) pendiente del backend-implementer con aval del architect; el caso de clases con cupo grupal va a 017.
- ¿La reserva desde administrador cobra al saldo del estudiante o queda como cobro manual?
