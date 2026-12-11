# Verificaciones 1-5 (revisión de código, solo lectura)

## 1) ¿Se evita que dos personas reserven el mismo horario/cancha a la vez?
**Respuesta: No.**
- Evidencia: `backend/src/infrastructure/database/models/BookingModel.ts:77-88` solo tiene índices normales (ninguno `unique`) y `ScheduleModel.ts:39-42` tampoco. `BookingService.ts:40-130` (`isCourtAvailable`) busca choques y después se crea la reserva (`BookingModel.create`, ~línea 395). Para clases: `ScheduleModel.findById` y `if (!schedule.isAvailable)` (~línea 340), luego `schedule.isAvailable = false; schedule.save()` (~359-362). No se usa transacción ni actualización atómica.
- Riesgo: si dos personas pulsan "reservar" casi al mismo tiempo, las dos pasan la comprobación y ambas quedan con el mismo horario o cancha (doble reserva).
- Arreglo: spec 007-gestion-canchas (canchas) y 015-reservas-recurrentes-y-espera / 017-clases-grupales-cupo (clases). Usar `findOneAndUpdate({_id, isAvailable:true}, ...)` atómico para clases y un bloqueo/índice único por franja para canchas.

## 2) ¿Alguna ruta deja ver o modificar datos de otro club (tenant)?
**Respuesta: Sí.**
- Cómo se resuelve: cabecera `x-tenant-id` en `application/middleware/tenant.ts:19-52` (`extractTenantId`). Solo valida que sea un ObjectId; no mira al usuario.
- La comprobación contra el usuario (`requireTenantAccess`, mismo archivo ~línea 64) solo se usa en `presentation/routes/tenant.ts:27-28`. En las demás rutas nadie verifica que el usuario pertenezca a ese club.
- Rutas riesgosas (usan `extractTenantId` sin `requireTenantAccess`):
  - `routes/tournament.ts:112-287`: crear/listar/ver/editar torneos, grupos, llaves, resultados.
  - `routes/match.ts:24` (registrar partido) y `routes/ranking.ts:20,27` (rankings).
  - `routes/payment.ts:11-15` (iniciar pago y similares).
  - `routes/professorDashboard.ts:12` (agenda/ganancias/horarios del profesor: filtra por la cabecera, `ProfessorDashboardController.ts:215-368`).
  - `routes/studentDashboard.ts:12` (`StudentDashboardController.ts:241-262` crea un registro alumno-club en el club indicado en la cabecera sin pedir permiso; `:380-396` lista profesores).
  - También `GET /student-dashboard/tenants/:tenantId/schedules` usa el id de la URL.
- Riesgo: un usuario con sesión válida puede cambiar la cabecera por el id de otro club y leer o cambiar torneos, rankings, pagos y horarios de ese club (y unirse a él sin invitación).
- Arreglo: spec 001-seguridad-permisos. Aplicar `requireTenantAccess` (o un único middleware de tenant) a todas las rutas con `extractTenantId`, y revisar la pertenencia del usuario.

## 3) ¿Qué versión de las rutas del profesor responde?
**Respuesta: Parcial. Responden las dos a la vez, y el orden decide.**
- Hay dos definiciones de `/api/professor-dashboard`: `routes/professor-dashboard.ts` (19 líneas: `/me`, `/profile`, `/students`), montada dentro de `routes/index.ts:26`, y `routes/professorDashboard.ts` (76 líneas, la completa: horarios, ganancias, tenants, etc.), montada en `presentation/server.ts:94`.
- En `server.ts:88` se monta `/api` (con `index.ts`) ANTES que `server.ts:94`. Express usa la primera que coincide: `/me`, `/profile`, `/students` los responde la versión corta (`professor-dashboard.ts`); el resto de rutas no existe en la corta y cae a la versión larga (`professorDashboard.ts`).
- Importante: la versión corta NO usa `extractTenantId`, por lo que `/me`, `/profile` y `/students` ignoran el club; `/students` llama a `professorController.listStudents` (otra implementación que la de la larga, `getStudents`). Además `/api/professor` (`routes/professor.ts`) es un tercer grupo (servicios, pagos, horarios).
- Riesgo: comportamiento confuso; la versión larga de esas 3 rutas es código muerto y los filtros por club no se aplican.
- Arreglo: spec nueva (limpieza de rutas duplicadas) o dentro de 001-seguridad-permisos; dejar una sola definición.

## 4) ¿Los casos de uso/controladores de torneos revisan el rol?
**Respuesta: No.**
- Evidencia: `routes/tournament.ts` solo usa `firebaseAuthMiddleware` + `extractTenantId` (sin middleware de rol). `TournamentController.ts` y los use cases (`CreateTournamentUseCase.ts`, `UpdateTournamentUseCase.ts`, `GenerateGroupsUseCase.ts`, `RecordTournamentMatchResultUseCase.ts`, `DeleteBracketUseCase.ts`) no leen el rol. Solo hay una comparación de club en `UpdateTournamentUseCase.ts:33` (y el club viene de la cabecera). `GetTournamentUseCase.ts:11` busca por id sin filtrar por club.
- Riesgo: cualquier alumno logueado puede crear/editar torneos, generar grupos, borrar llaves o cargar resultados.
- Arreglo: spec 009-confianza-ranking-torneos (roles) junto con 001-seguridad-permisos.

## 5) ¿Qué camino de registro usa la app y se corrige el rol con Google?
**Respuesta: Firebase (no `/api/auth/register`); el rol NO se corrige con Google.**
- Evidencia: `mobile/lib/features/auth/domain/services/auth_service.dart:~510` hace POST a `$_baseUrl/firebase/register` (`/api/auth/firebase/register`, `routes/firebaseAuth.ts:12`) con el rol elegido en `register_screen.dart:28,594`. Con Google (`auth_service.dart:41-88`, botón en `register_screen.dart:607` y `login_screen.dart:377`) solo se llama `_authenticateWithBackend` -> `/firebase/verify`, y el servidor crea el usuario como `role: 'student'` por defecto (`FirebaseAuthController.ts:114-119`). No hay ningún paso posterior que cambie el rol.
- Riesgo 1: quien se registra con Google como "profesor" queda como alumno. Riesgo 2: `/firebase/register` no exige token ni Zod y toma `role` y `firebaseUid` del cuerpo (`FirebaseAuthController.ts:197`); el modelo acepta `super_admin` y `tenant_admin` (`AuthUserModel.ts:22`), así que alguien podría registrarse con un rol de administrador y el código lo guarda tal cual (`FirebaseAuthController.ts:244-249`: `role: role`); sin token, cualquiera podría crear una cuenta admin conociendo el endpoint (no probado contra el servidor).
- Arreglo: spec 002-acceso-y-registro (elegir rol tras Google, y exigir token Firebase + lista blanca student/professor en el registro).
