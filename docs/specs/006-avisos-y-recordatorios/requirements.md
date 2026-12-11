# 006 Avisos y recordatorios (mínimo)

Status: Draft
Ola: 2 (Fase A). Esfuerzo: M (mínimo: correo de cancelación y recordatorio 24 h).

## Problema
- No existe envío a estudiantes: `EmailService.ts` solo envía correos de leads de la landing e invitaciones (`sendInvitationEmail`, línea ~259). Sin SMTP configurado solo registra en log (`EmailService.ts:13`).
- No hay push: `mobile/pubspec.yaml` no incluye firebase_messaging ni notificaciones locales; el backend no usa FCM.
- No hay tarea programada ni cola en el backend (por verificar con búsqueda de cron/scheduler).
- Cancelar una clase no avisa a nadie.

## Decisiones Ronda 2 (propuesta, pendiente de confirmar por el dueño)
- Correo: Brevo (plan gratis, unos 300 correos/día, por verificar) o Resend; ambos piden verificar un dominio.
- Recordatorios: cron externo gratuito (cron-job.org) llama cada 10 minutos a un endpoint protegido con secreto; esas llamadas también mantienen despierto a Render.
- Costo estimado: 0 USD/mes al inicio; si no basta, plan básico de Render ronda 7 USD/mes (estimación, por verificar).
- Push y opción de apagar recordatorios: después.

## Propuesta (pendiente de confirmar por el dueño)
Primero correo (ya existe la base SMTP); push después de validar el piloto. **Propuesta.**
Recordatorio solo 24 h; el de 2 h y "pago pendiente" quedan fuera. **Propuesta.**

## Objetivos
- Correo al estudiante cuando se cancela su reserva (por club o profesor), con el monto devuelto si aplica.
- Correo al profesor cuando un estudiante cancela.
- Recordatorio de 24 h antes de la clase, sin duplicados.

## No objetivos
- Push móvil, SMS/WhatsApp, recordatorio 2 h, aviso de pago pendiente, preferencias avanzadas, plantillas editables por club.

## Criterios de aceptación
- WHEN una reserva se cancela (004), THE SYSTEM SHALL enviar correo al estudiante con fecha, hora, cancha y devolución, sin bloquear la cancelación si el envío falla.
- WHEN un estudiante cancela, THE SYSTEM SHALL avisar por correo al profesor de esa clase.
- WHEN faltan aproximadamente 24 h para una reserva confirmada, THE SYSTEM SHALL enviar un recordatorio una sola vez por reserva.
- WHEN la reserva se cancela antes del recordatorio, THE SYSTEM SHALL no enviarlo.
- WHEN el correo del usuario falta o es inválido, THE SYSTEM SHALL omitir el envío y registrarlo.
- WHEN el cron externo llama al endpoint de recordatorios sin el secreto correcto, THE SYSTEM SHALL responder 401 y no enviar nada.
- WHEN el cron llama dos veces para la misma reserva (o dos instancias a la vez), THE SYSTEM SHALL marcarla como enviada de forma atómica y enviar un solo correo.
- WHEN un usuario desactiva los avisos, THE SYSTEM SHALL respetarlo (si se aprueba la pregunta 3).
- WHEN el servidor reinicia o hay varias instancias, THE SYSTEM SHALL no duplicar recordatorios.

## Preguntas abiertas (dueño)
1. ¿Correo primero y push después, o ambos desde el inicio?
2. ¿Hay cuenta SMTP/servicio de correo de producción? (acción del dueño: credenciales en Render).
3. ¿Se ofrece opción de apagar recordatorios?
4. Render free puede dormir el servicio: ¿se acepta un planificador externo (ping/cron) o se paga plan siempre activo?
