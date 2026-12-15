# 016 - Diseno

Status: Draft
Dependencias: 004, 005, 014

- Modelo: `Booking` gana `participants[]` {studentId, share, status: invited|accepted|declined|removed, paidAt} y `isOpen`. Organizador sigue siendo `studentId`. Las transacciones por jugador se registran en el historial de dinero (spec 005).
- Capas: casos `InvitePlayers`, `RespondInvitation`, `ListOpenBookings`, `SplitPayment`. Reutilizar pagos y saldo existentes.
- API (propuesta): POST /student/bookings/:id/invitations, POST /student/invitations/:id/accept|decline, GET /student/open-bookings.
- Seguridad: solo jugadores del mismo tenant; el organizador es el unico que invita o abre; evitar cobros a quien no acepto.
- Pruebas: reparto con redondeo, saldo insuficiente, cancelacion con varios pagos, doble aceptacion.
- Depende de 014 (deporte) para que solo canchas de pádel permitan 4 jugadores.

Nota: todo lo marcado como propuesta o API propuesta queda sujeto a aprobacion del dueno.
