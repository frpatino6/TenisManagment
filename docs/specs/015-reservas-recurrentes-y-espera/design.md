# 015 - Diseno

Status: Approved
Dependencias: 004, 006, 007 (disponibilidad)

- Modelo: `Booking` gana `seriesId` (opcional, indexado) y `Booking` conserva una fecha por documento (cada fecha es una reserva normal; simple y compatible con cancelacion y pagos existentes). Nueva coleccion `WaitlistEntry` {tenantId, studentId, scheduleId|courtId+fecha+hora, status: waiting|notified|expired|fulfilled, notifiedAt}; indice unico (tenantId, studentId, slot).
- Capas: caso de uso `CreateRecurringBooking` que reutiliza el caso de reserva existente en bucle con chequeo de disponibilidad; `JoinWaitlist`, `NotifyWaitlistOnRelease` (gancho en la cancelacion).
- API (propuesta): POST /student/bookings/recurring, DELETE /student/bookings/series/:seriesId, POST/DELETE /student/waitlist. Respuesta con listas created/skipped.
- Seguridad: todo filtrado por tenantId y por el estudiante autenticado; tope de semanas (propuesta 12) y de entradas de espera por alumno.
- Pruebas: disponibilidad parcial, cancelacion de una fecha vs serie, orden de espera, concurrencia (dos cancelaciones a la vez avisan una sola vez).
- Riesgo: reservas simultaneas. Verificar antes que existe proteccion contra doble reserva (pendiente del handoff de priorizacion).

Nota: todo lo marcado como propuesta o API propuesta queda sujeto a aprobacion del dueno.
