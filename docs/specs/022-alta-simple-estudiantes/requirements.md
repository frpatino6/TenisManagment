# 022 Alta simple de estudiantes

Status: Approved | Ola 1 | Esfuerzo: M | Origen: decisión del dueño (alta lo más simple posible)

## Problema
- La spec 001 hizo que `GET /api/student-dashboard/tenants/available` (`StudentDashboardController.ts:1308`) solo devuelva clubes donde el alumno ya es miembro. Un alumno nuevo ve la lista vacía en `/select-tenant` y solo puede entrar con código o QR.
- Quien no tiene código ni QR queda bloqueado.
- Hoy `joinStudentByCode` (`TenantService.ts:453`) une de inmediato; `BookingService.ts:370` también crea el vínculo al reservar (por verificar que ninguna ruta llegue ahí sin ser miembro).

## Objetivos
Que un alumno o cliente nuevo elija su club de una lista y quede admitido sin pedir código a nadie. Código y QR siguen como atajos opcionales.

## Fuera de alcance
Buscador por ciudad o mapa, pagos al unirse, varios administradores aprobando, notificaciones push (solo un aviso dentro de la app).

## Decisiones (dueño, 2026-12-15; reemplazan las del PO)
1. Lista de clubes: solo id, nombre y logo, clubes activos y visibles. Ruta `GET /api/student-dashboard/tenants/directory`. `tenants/available` no cambia.
2. Elegir un club de la lista une al alumno o cliente de INMEDIATO: `POST /api/student-dashboard/tenants/:tenantId/join`. Sin solicitud ni aprobación; el administrador del club no aprueba nada y el panel no tiene esa opción.
3. Quien solo quiere alquilar cancha usa el mismo flujo y queda como cliente del club. Reservar sin ser miembro sigue prohibido.
4. Club privado: el administrador puede sacar su club de la lista (`PATCH /api/tenant/directory-listing`); un club oculto no se puede unir por la lista (404), solo con código o QR.
5. Cambia el criterio 10 de la 001: la unión también puede ser eligiendo el club en la lista. Los demás criterios de la 001 no cambian.

## Criterios de aceptación
1. CUANDO un alumno sin clubes abre `/select-tenant`, EL SISTEMA DEBERÁ mostrar la lista de clubes activos con nombre y logo.
2. EL SISTEMA DEBERÁ NOT devolver en el directorio ningún dato fuera de id, nombre y logo.
3. CUANDO el alumno toca "Unirme" en un club de la lista, EL SISTEMA DEBERÁ vincularlo de inmediato y llevarlo al inicio, sin pasos intermedios.
4. CUANDO el alumno ya es miembro, EL SISTEMA DEBERÁ responder igual sin duplicar el vínculo.
5. CUANDO el club está inactivo, oculto o no existe, EL SISTEMA DEBERÁ responder 404.
6. EL SISTEMA DEBERÁ limitar el directorio y la unión por límite de peticiones.
7. CUANDO el administrador apaga "Visible en el directorio", EL SISTEMA DEBERÁ ocultar su club de la lista.
8. CUANDO el alumno ingresa un código o escanea el QR válido, EL SISTEMA DEBERÁ unirlo de inmediato, sin cambios.
9. EL SISTEMA DEBERÁ NOT mostrar al cliente recién unido datos de otros alumnos (las rutas siguen filtradas por club).
10. La pantalla de selección de club siempre ofrece "Cerrar sesión".
