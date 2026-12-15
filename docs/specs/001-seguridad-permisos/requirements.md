# 001 Seguridad y permisos

Status: Draft | Ola 1 | Esfuerzo: M | Origen: INFORME.md puntos 1, 2, 3, 6 y duplicados

## Problema
- El aviso de pago de Wompi solo se valida si trae firma: `WompiAdapter.ts:105-106` salta la verificación cuando falta `signature.checksum` o `eventsKey`. Se puede simular un pago aprobado.
- `deleteSchedule` (`ProfessorDashboardController.ts:1163-1190`) busca el horario por id y lo borra sin comprobar que sea del profesor ni del club. Lo mismo se debe revisar en block/unblock/complete/cancel-booking.
- Las rutas de torneos solo usan `firebaseAuthMiddleware` + `extractTenantId` (`tournament.ts:112`); no hay control de rol. Por verificar si los casos de uso lo comprueban.
- El super admin cae en pantallas de alumno (`app_router.dart` no tiene destino para ese rol).
- Verificado: torneos sin revisión de rol. `TournamentController` y sus casos de uso no leen el rol; cualquier alumno logueado crea/edita torneos, genera grupos, borra llaves y carga resultados. `GetTournamentUseCase.ts:11` busca por id sin filtrar por club.
- Verificado: el club (`x-tenant-id`) no se comprueba contra el usuario. `extractTenantId` (`application/middleware/tenant.ts:19-52`) solo valida el formato; `requireTenantAccess` (mismo archivo ~64) solo se usa en `routes/tenant.ts:27-28`. Sin comprobación: `routes/tournament.ts:112-287`, `routes/match.ts:24`, `routes/ranking.ts:20,27`, `routes/payment.ts:11-15`, `routes/professorDashboard.ts:12`, `routes/studentDashboard.ts:12` (`StudentDashboardController.ts:241-262` crea el vínculo alumno-club sin permiso; `GET /student-dashboard/tenants/:tenantId/schedules` usa el id de la URL). Un usuario con sesión puede leer/cambiar datos de otro club.
- Verificado: dos versiones de rutas del profesor responden a la vez. `routes/professor-dashboard.ts` (corta: `/me`, `/profile`, `/students`) va dentro de `routes/index.ts:26`, montada en `server.ts:88`; `routes/professorDashboard.ts` (completa) en `server.ts:94`. La corta gana en esas 3 rutas y no usa `extractTenantId` (ignora el club); `/students` llama `listStudents`, distinto de `getStudents` de la larga (código muerto). Además `routes/professor.ts` (`/api/professor`) es un tercer grupo.
- `routes/test.ts:9` expone `simulate-wompi-payment`; AGENTS.md prohíbe rutas de debug. Por revisar que no esté activa en producción.

## Objetivos
Cerrar los huecos de permisos y pagos falsos sin cambiar funcionalidad visible.

## Fuera de alcance
Ranking (009), panel del dueño (011), roles nuevos.

## Criterios de aceptación
1. WHEN llega un aviso de Wompi sin firma, o el club no tiene `eventsKey`, THE SYSTEM SHALL rechazarlo con error y no registrar pago. Antes de desplegar este rechazo se aplica la migración Wompi de 4 pasos (ver diseño); propuesta, pendiente de confirmar por el dueño.
2. WHEN la firma no coincide, THE SYSTEM SHALL rechazarlo y registrar el intento en el log.
2b. WHEN un club tiene Wompi activo y no tiene `eventsKey` tras el despliegue del rechazo, THE SYSTEM SHALL mostrarlo como "cobro online pendiente de configurar" y ofrecer solo pago manual (paso d de la migración).
3. WHEN un profesor intenta borrar, bloquear, desbloquear, completar o cancelar un horario que no es suyo o es de otro club, THE SYSTEM SHALL responder 403 sin modificar nada.
4. WHEN un usuario que no es administrador del club crea, edita, genera llaves/grupos o borra en un torneo, THE SYSTEM SHALL responder 403.
5. WHEN un estudiante o profesor consulta o inscribe en un torneo, THE SYSTEM SHALL seguir permitiéndolo (solo lectura/inscripción).
6. WHEN un super administrador abre la app, THE SYSTEM SHALL mostrar una pantalla simple "Esta cuenta se gestiona desde el panel del dueño" con cerrar sesión.
7. WHEN un usuario entra por URL a una pantalla de otro rol, THE SYSTEM SHALL redirigirlo a su inicio.
8. THE SYSTEM SHALL tener un solo conjunto de rutas del profesor (una sola definición de `/api/professor-dashboard`), sin cambiar las URL que usa la app.
9. WHEN un usuario envía un `x-tenant-id` (o `:tenantId` en la URL) de un club al que no pertenece, en rutas de torneos, partidos, ranking, pagos, panel del profesor o panel del alumno, THE SYSTEM SHALL responder 403 sin leer ni modificar datos.
10. WHEN un alumno pide unirse a un club desde el panel del alumno, THE SYSTEM SHALL crear el vínculo solo si presenta un código válido del club o si el admin ya lo registró; sin código válido, responder 403 y no crear el vínculo. THE SYSTEM SHALL NOT ofrecer búsqueda abierta de clubes para unirse. El admin puede compartir y cambiar el código del club (propuesta, pendiente de confirmar por el dueño; supuesto, por verificar: hoy la app permite unirse sin código, comprobar en `StudentDashboardController.ts:241-262`).
11. WHEN `/api/professor-dashboard/me`, `/profile` o `/students` reciben una petición, THE SYSTEM SHALL filtrar por el club del usuario igual que el resto de rutas del panel del profesor.
12. WHEN el servidor corre en producción, THE SYSTEM SHALL NOT exponer `routes/test.ts` (`simulate-wompi-payment`).

## Decisiones (propuesta, pendiente de confirmar por el dueño)
- Rutas de profesor: confirmar con búsqueda en `mobile/lib` qué URL usa la app antes de borrar duplicadas; se conserva el conjunto completo y se fusionan `/me`, `/profile`, `/students`.
- Torneos: el piloto usa solo rol `admin` del club para escribir (criterio 4); roles por club se posponen.
- Unión alumno-club: por código del club o registro por el admin (criterio 10, ronda 2 punto 2).
