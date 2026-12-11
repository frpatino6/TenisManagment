# Tareas 006

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/006-avisos-y-recordatorios` (o `fix/006-avisos-y-recordatorios`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Rama: `feature/006-avisos-y-recordatorios`. Cancelación depende de 004 (tarea 3).

1. El dueño (manual): elegir proveedor de correo (Brevo o Resend), verificar dominio, crear el cron en cron-job.org (cada 10 min, header con secreto), y cargar credenciales SMTP y `JOBS_SECRET` en Render; decidir cómo se dispara el recordatorio (cron externo). Done: variables cargadas.
2. db-schema-designer: `reminderSentAt` en Booking con índice; preferencia opcional. Files: `BookingModel.ts`, `UserPreferencesModel.ts`. Done: tsc ok.
3. api-contract-writer: contrato de `POST /internal/jobs/send-reminders` y plantillas de mensaje. Done: documentado.
4. backend-implementer: `NotificationPort` + implementación por correo, `SendRemindersUseCase` con reclamo atómico y avisos de cancelación. Files: `application/use-cases/`, `infrastructure/services/EmailService.ts`, ruta interna. Done: tests unit pasan (idempotencia con dos llamadas seguidas = un envío, 401 sin secreto, cancelada, fallo de correo).
5. security-auditor: revisar endpoint con secreto, plantillas, datos personales.
6. code-reviewer: revisar el PR completo. Done: sin bloqueantes.

Nota: no hay tareas Flutter salvo la opción de apagar avisos (opcional, solo si se aprueba la pregunta 3: flutter-implementer + flutter-test-generator).
