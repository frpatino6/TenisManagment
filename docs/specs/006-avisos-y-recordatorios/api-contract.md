# Contrato API — job interno de recordatorios (spec 006)

## Variables de entorno

| Variable | Requisito | Descripción |
|---|---|---|
| `JOBS_SECRET` | Opcional (si falta, el endpoint falla cerrado con 401) | Secreto del cron externo; mínimo 32 caracteres. Configurar en Render junto a las SMTP (`SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS`, `SMTP_FROM`). |

## `POST /internal/jobs/send-reminders`

Endpoint operativo invocado por el cron externo (cron-job.org, cada 10 minutos). No se expone a usuarios de la app.

### Autenticación

- Header `x-jobs-secret: <JOBS_SECRET>`, comparado en tiempo constante (hash SHA-256 + `timingSafeEqual`).
- Sin secreto válido, secreto incorrecto o `JOBS_SECRET` sin configurar: `401`. El chequeo de secreto corre antes del rate limit, así que ráfagas sin secreto no agotan el cupo.
- Rate limit: máximo 10 peticiones por minuto por IP; al superarlo con secreto válido: `429`.

### Request

Sin body.

### Response 200

```json
{
  "success": true,
  "data": {
    "selected": 1,
    "claimed": 1,
    "sent": 1,
    "failed": 0,
    "skipped": 0
  },
  "message": "Recordatorios procesados"
}
```

- `selected`: reservas confirmadas en la ventana (~24 h antes del inicio; en clases se usa `schedule.startTime`, en alquileres `bookingDate`).
- `claimed`: reservas reclamadas atómicamente (`reminderSentAt`).
- `sent`: correos enviados.
- `failed`: fallos de envío (SMTP); no interrumpen el lote.
- `skipped`: omisiones — correo del estudiante ausente o inválido, o reserva ya reclamada por otra ejecución (idempotencia).

### Errores

- `401` `{ "success": false, "message": "No autorizado" }`
- `429` `{ "success": false, "message": "Demasiadas peticiones. Intenta más tarde." }`
- `500` formato de error estándar si el job lanza (fallo de base de datos).

## Notas

- Idempotente: dos ejecuciones concurrentes o seguidas envían un solo correo por reserva.
- Sin PII en logs: solo identificadores no personales (`bookingId`).
