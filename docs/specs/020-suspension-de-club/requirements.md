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

## Preguntas 1 a 4: cerradas (Propuesta, pendiente de confirmar por el dueño; Ronda 2, punto 4)
1. Reservas futuras: se dejan vivas, no se cancelan solas. La cancelación y devolución de un caso concreto la hace el dueño a mano.
2. El alumno ve el club suspendido en su lista con etiqueta "club suspendido" (hoy se oculta, `TenantService.ts:197,220,244`), con reservas, saldo e historial en solo lectura. Nadie reserva, paga ni recarga.
3. El profesor ve su agenda en lectura.
4. Aviso por correo al admin si 006 ya existe; si no, el dueño avisa por WhatsApp.
- WHEN un club se suspende THE SYSTEM SHALL dejar vivas sus reservas futuras sin cancelarlas ni mover dinero.
- WHEN un alumno lista sus clubes y uno está suspendido THE SYSTEM SHALL mostrarlo con la etiqueta "club suspendido" y sus reservas, saldo e historial en solo lectura.
- WHEN un profesor de un club suspendido abre su agenda THE SYSTEM SHALL mostrarla en solo lectura.
- WHEN el club se suspende y 006 existe THE SYSTEM SHALL enviar correo al admin del club.
