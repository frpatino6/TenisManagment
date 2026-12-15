# Diseño 006

Status: Draft

## Estado actual (verificado)
- `EmailService` (nodemailer, SMTP opcional) con métodos solo para leads e invitación; modo log sin credenciales.
- Sin FCM en backend ni en `mobile/pubspec.yaml`. Sin evidencia de planificador de tareas (por verificar: grep cron/schedule en `backend/src` y `server`).
- Reserva guarda fecha y hora (`BookingModel`); estudiante ligado a AuthUser con correo.

## Opciones
1. Correo vía `EmailService` + trabajo periódico dentro del proceso (`setInterval`/node-cron). Simple; riesgo si Render duerme o hay 2 instancias.
2. Correo + endpoint protegido por secreto invocado por cron externo (Render Cron Job o GitHub Actions). Robusto ante sueño de la instancia; requiere acción del dueño.
3. Cola (BullMQ/Redis) + push. Excesivo para el piloto.

## Decisión
Opción 2 para recordatorios (propuesta, pendiente de confirmar por el dueño): proveedor de correo Brevo (o Resend) por SMTP/API con dominio verificado; cron externo gratuito (cron-job.org) cada 10 minutos contra el endpoint protegido; costo estimado 0 USD/mes (plan Render básico ~7 USD/mes si hiciera falta, por verificar), con un puerto `NotificationPort` (`sendBookingCancelled`, `sendBookingReminder`) implementado por correo; así push se agrega después sin tocar casos de uso. Las notificaciones de cancelación se disparan desde `CancelBookingUseCase` (004) de forma desacoplada (no esperar, capturar errores, loguear).
Idempotencia: marca `reminderSentAt` en la reserva con `findOneAndUpdate` condicional antes de enviar (reclamo atómico).

## Datos (db-schema-designer)
- `Booking.reminderSentAt?: Date`. Índice `{status:1, bookingDate:1, reminderSentAt:1}` para la consulta de ventana.
- `UserPreferences` (existe `UserPreferencesModel.ts`): `emailReminders?: boolean` (si se aprueba pregunta 3).

## API (api-contract-writer)
- `POST /internal/jobs/send-reminders` protegido por header con secreto (`JOBS_SECRET` en env), no expuesto a usuarios; devuelve conteos. Sin rutas de debug: es un endpoint operativo con secreto, documentado.
- Sin cambios en endpoints públicos salvo preferencia opcional.

## Seguridad
- Secreto comparado en tiempo constante; rate limit; sin datos personales en logs más allá del id. Plantillas escapan HTML. Env vars: `JOBS_SECRET`, SMTP existentes. Configurar secretos en Render: acción manual del dueño.

## Pruebas
- Unit: endpoint sin secreto responde 401, selección de ventana, idempotencia (dos ejecuciones = un envío), no enviar si cancelada, tolerancia a fallo de correo; plantillas. Integración: endpoint con y sin secreto.

## Dependencias
- Cancelación (004) para el aviso de cancelación. Recordatorio es independiente.
