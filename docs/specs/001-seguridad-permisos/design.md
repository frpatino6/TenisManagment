# Diseño 001

Status: Draft

## Capas
- Backend: `infrastructure/services/payment/adapters/WompiAdapter.ts` (verificación obligatoria), `application/controllers/ProfessorDashboardController.ts` (dueño del horario: comparar `schedule.professorId` y `tenantId` con el profesor autenticado), `presentation/routes/tournament.ts` (middleware de rol admin en rutas de escritura), rutas de profesor duplicadas.
- Club: aplicar `requireTenantAccess` (o un único middleware de tenant) a todas las rutas con `extractTenantId` (`tournament`, `match`, `ranking`, `payment`, `professorDashboard`, `studentDashboard`); en `studentDashboard` revisar el `:tenantId` de la URL y la creación del vínculo alumno-club (`StudentDashboardController.ts:241-262`). Webhook de pago (`payment.ts:20`) queda fuera: se autentica por firma.
- Rutas del profesor: dejar una sola definición de `/api/professor-dashboard`. Fusionar `/me`, `/profile`, `/students` de `professor-dashboard.ts` en `professorDashboard.ts` (con `extractTenantId`), quitar el montaje de `routes/index.ts:26` o el de `server.ts:94`, y decidir entre `listStudents` y `getStudents`. Confirmar el uso real de `/api/professor` antes de tocarlo.
- `routes/test.ts`: montar solo si `NODE_ENV !== 'production'` o eliminarla (la simulación de Wompi puede vivir en un test).
- Mobile: `core/router/app_router.dart` (redirect por rol, ruta de super admin), una pantalla nueva mínima.
- Reutilizar middlewares de rol existentes; si no hay, uno pequeño en `application/middleware/`.

## Datos y API
Sin cambios de modelo. Cambia el contrato solo en errores: 401/403 nuevos (formato `{ success:false, message }`). Verificar compatibilidad con `TestController.simulateWompiPayment` (solo desarrollo; ya genera checksum, `TestController.ts:53`).

## Seguridad
- Comparación de checksum en tiempo constante.
- Fallar cerrado: sin firma = rechazo.
- Riesgo: clubes sin `eventsKey` configurada dejarán de recibir pagos online; confirmar con el dueño cuáles tienen Wompi activo.
- Riesgo: la app puede llamar rutas duplicadas; unificar solo tras confirmar uso.

## Pruebas
Unit: adapter (sin firma, firma mala, firma buena), controlador de horarios (dueño y no dueño, otro club), middleware de rol en torneos, middleware de club (miembro vs. ajeno, por cada ruta listada), rutas del profesor (una sola definición, `/me` filtra por club), `routes/test.ts` no montada en producción. Flutter: redirect por rol y pantalla de super admin. Suite completa una vez al final.
