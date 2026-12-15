# 022 Alta simple de estudiantes

Status: Draft | Ola 1 | Esfuerzo: M | Origen: decisión del dueño (alta lo más simple posible)

## Problema
- La spec 001 hizo que `GET /api/student-dashboard/tenants/available` (`StudentDashboardController.ts:1308`) solo devuelva clubes donde el alumno ya es miembro. Un alumno nuevo ve la lista vacía en `/select-tenant` y solo puede entrar con código o QR.
- Quien no tiene código ni QR queda bloqueado.
- Hoy `joinStudentByCode` (`TenantService.ts:453`) une de inmediato; `BookingService.ts:370` también crea el vínculo al reservar (por verificar que ninguna ruta llegue ahí sin ser miembro).

## Objetivos
Que un alumno o cliente nuevo elija su club de una lista y quede admitido sin pedir código a nadie. Código y QR siguen como atajos opcionales.

## Fuera de alcance
Buscador por ciudad o mapa, pagos al unirse, varios administradores aprobando, notificaciones push (solo un aviso dentro de la app).

## Decisiones del PO
1. Datos de cada club en la lista: solo nombre, logo e id. Nada de dirección, teléfono, precios, horarios, canchas, profesores ni alumnos. Ruta nueva y aparte: `GET /api/student-dashboard/tenants/directory`, solo clubes activos y que el club haya dejado visibles. `tenants/available` sigue devolviendo solo los clubes del alumno.
2. Elegir un club de la lista crea una SOLICITUD que aprueba el administrador del club; no une de inmediato. Motivo: la 001 quitó la unión abierta por privacidad y seguridad; cualquiera podría entrar a datos de un club. Con código o QR sigue siendo unión inmediata (el código ya es prueba de invitación). Mientras está pendiente, el alumno solo ve "Solicitud enviada a [club]" y no ve datos del club.
3. Quien solo quiere alquilar cancha: mismo flujo y misma solicitud. Queda como alumno/cliente del club (no hay rol aparte). Tras la aprobación puede reservar canchas aunque no tome clases. Reservar sin ser miembro sigue prohibido.
4. Cambia el criterio 10 de la 001: la unión ya no es solo por código o registro del administrador; también por solicitud aprobada. Los demás criterios de la 001 (incluido el 9, 403 en club ajeno) no cambian.

## Criterios de aceptación
1. CUANDO un alumno sin clubes abre `/select-tenant`, EL SISTEMA DEBERÁ mostrar la lista de clubes activos con nombre y logo.
2. EL SISTEMA DEBERÁ NOT devolver en el directorio ningún dato fuera de id, nombre y logo.
3. CUANDO el alumno elige un club de la lista, EL SISTEMA DEBERÁ crear una solicitud pendiente y mostrar "Solicitud enviada".
4. CUANDO ya existe una solicitud pendiente del mismo alumno para ese club, EL SISTEMA DEBERÁ NOT crear otra.
5. MIENTRAS la solicitud está pendiente, EL SISTEMA DEBERÁ responder 403 en rutas del club y NOT mostrar horarios, precios ni canchas.
6. CUANDO el administrador del club aprueba la solicitud, EL SISTEMA DEBERÁ vincular al alumno al club; SI la rechaza, DEBERÁ quedar sin acceso y poder volver a solicitar tras 7 días.
7. CUANDO el administrador abre su panel, EL SISTEMA DEBERÁ mostrar las solicitudes pendientes de su club únicamente (nunca de otro club).
8. CUANDO el alumno ingresa un código o escanea el QR válido, EL SISTEMA DEBERÁ unirlo de inmediato, sin cambios.
9. EL SISTEMA DEBERÁ limitar las solicitudes por alumno (máx. 5 pendientes a la vez) y el directorio por límite de peticiones.
10. CUANDO el alumno abre la app con solicitud pendiente, EL SISTEMA DEBERÁ mostrar el estado (pendiente, aprobada, rechazada) y NOT pantallas de alumno con datos del club.

## Preguntas abiertas
- ¿El club puede quedar fuera del directorio (opción "club privado")? Propuesta: sí, un interruptor en el panel del administrador, visible por defecto.
- ¿Aprobación automática opcional por club? Propuesta: no en esta spec.
