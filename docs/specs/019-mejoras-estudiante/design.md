# 019 - Diseno

Status: Approved
Dependencias: 004 (reprogramar), 005 (recibos)

- Modelo: `Booking` gana `rating` {score, createdAt} (o coleccion `Review`; Propuesta: coleccion aparte para poder recalcular promedio); recibo se genera bajo demanda desde `Payment`/`Transaction`, sin guardar archivo; reprogramar actualiza `scheduleId`/`bookingDate` con un registro de historial.
- Capas: `RateBooking`, `GetReceipt`, `RescheduleBooking` (reutiliza chequeo de disponibilidad y politica 004), `DeleteStudentAccount` (anonimiza en StudentModel, AuthUserModel y Firebase).
- API (propuesta): POST /student/bookings/:id/rating, GET /student/payments/:id/receipt, POST /student/bookings/:id/reschedule, DELETE /student/account.
- Seguridad: solo el dueno de la reserva califica o reprograma; borrado exige reautenticacion; revisar retencion legal de registros de pago. Cumple requisito de tiendas de apps (borrado de cuenta).
- Pruebas: una calificacion por clase, promedio, plazo de reprogramacion, anonimizacion sin tocar finanzas.
- Dividir en 4 entregas independientes si el presupuesto es limitado (borrar cuenta primero por requisito de tiendas).

Nota: todo lo marcado como propuesta o API propuesta queda sujeto a aprobacion del dueno.
