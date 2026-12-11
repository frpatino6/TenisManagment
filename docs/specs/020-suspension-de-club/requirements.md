# 020 Suspensión de club

Status: Draft
Ola: Hallazgos. Prioridad: Piloto. Esfuerzo: M.

## Problema
- Desactivar un club solo pone `isActive=false` (`SuperAdminController.ts:270-295`); no cancela ni avisa.
- El bloqueo "Tenant inactivo" solo corre en `requireTenantAccess`, usado en rutas del administrador (`presentation/routes/tenant.ts:28`).
- Rutas de alumno (`presentation/routes/studentDashboard.ts:10-12`) y `POST /api/payments/init` (`payment.ts:11`) solo usan login y `extractTenantId`. `bookCourt`, `bookLesson` y el pago no revisan `isActive`.
- Resultado: un club suspendido sigue aceptando reservas y dinero online.

## Objetivos
- Un club suspendido no acepta entrada operativa, reservas ni pagos de alumnos y profesores.
- Mensaje claro y código de error estable para que la app lo muestre.
- Reactivación que devuelve todo a la normalidad sin perder datos.

## No objetivos
- Cobranza, planes y días de gracia (012).
- Cancelar o reembolsar reservas automáticamente (ver pregunta 2).
- Borrar datos del club.

## Propuesta (pendiente de confirmar por el dueño)
- Suspender nunca borra datos (decisión 6). **Propuesta.**
- Alumnos y profesores siguen pudiendo autenticarse, pero reciben 403 `TENANT_SUSPENDED` en rutas operativas del club. **Propuesta.**
- El saldo del alumno se conserva intacto. **Propuesta.**

## Criterios de aceptación
- WHEN un alumno o profesor llama a una ruta con `X-Tenant-ID` de un club inactivo, THE SYSTEM SHALL responder 403 con código `TENANT_SUSPENDED` y mensaje "Este club está suspendido temporalmente".
- WHEN un alumno intenta reservar cancha o clase en un club inactivo, THE SYSTEM SHALL rechazar sin crear reserva ni pago.
- WHEN se inicia un pago (`/payments/init`) para un club inactivo, THE SYSTEM SHALL rechazarlo sin crear la transacción.
- WHEN llega el webhook de Wompi de un pago iniciado antes de la suspensión, THE SYSTEM SHALL procesarlo y acreditar normalmente (no perder dinero ya cobrado).
- WHEN un club está inactivo, THE SYSTEM SHALL permitir al alumno ver su historial y saldo en modo solo lectura. **Propuesta.**
- WHEN el super admin reactiva el club, THE SYSTEM SHALL permitir de inmediato todas las operaciones sin acción extra.
- WHEN la app recibe `TENANT_SUSPENDED`, THE SYSTEM SHALL mostrar una pantalla o aviso con el mensaje y sin reintentos automáticos.
- WHEN un usuario pertenece a varios clubes y uno está suspendido, THE SYSTEM SHALL seguir operando los demás.

## Preguntas abiertas
1. Reservas futuras al suspender: se dejan vivas (propuesta mínima) o se cancelan con devolución al saldo (depende de 004)?
2. Se muestra el club suspendido en la lista del alumno con etiqueta, o se oculta (hoy se oculta, `TenantService.ts:197,220,244`)?
3. Los profesores del club suspendido pueden ver su agenda en lectura?
4. Se notifica por correo al admin del club al suspender (depende de 006)?
