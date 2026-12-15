# Verificaciones 6 a 10 (revisión de código, solo lectura)

Rutas relativas a `backend/src/` salvo que se indique.

## 6) Al desactivar un club, ¿alumnos pueden entrar, reservar y pagar?

**Respuesta: Sí, pueden (falla parcial del bloqueo).**

Evidencia:
- Desactivar: `application/controllers/SuperAdminController.ts:270-295` solo pone `isActive=false`. No cancela reservas ni avisa a nadie.
- El bloqueo "Tenant inactivo" existe en `application/services/TenantService.ts:280`, pero solo se aplica con `requireTenantAccess`, que se usa únicamente en `presentation/routes/tenant.ts:28` (rutas del administrador del club).
- Rutas del alumno (`presentation/routes/studentDashboard.ts:10-12`) solo usan login + `extractTenantId`; no validan que el club esté activo. `bookCourt` y `bookLesson` (`StudentDashboardController.ts:851, 1110`) y `BookingService.ts:282` leen el tenant pero no revisan `isActive`.
- Pagos: `application/controllers/PaymentController.ts:68-102` y el webhook (`presentation/routes/payment.ts:20`) no revisan `isActive`.
- Lo único que se oculta: el club desaparece de las listas (`TenantService.ts:197,220,244`) y `getTenantSchedules` responde "no está activo" (`StudentDashboardController.ts:651`).

Riesgo (simple): el club "apagado" sigue funcionando para quien ya tenía su ID: el alumno puede reservar y pagar online dinero a un club suspendido (por ejemplo por falta de pago o cierre). Las reservas existentes quedan vivas.

Arreglo: spec nueva "suspensión de club" (o ampliar `012-planes-y-suscripcion`): middleware único que rechace con 403 si el tenant está inactivo en rutas de alumno, profesor y pagos; decidir qué pasa con reservas futuras y saldos (cancelar/reembolsar, ver `004-cancelacion-y-reembolsos`).

## 7) ¿El cobro online (Wompi) se configura fuera de la pantalla del admin?

**Respuesta: Parcial. Las llaves de Wompi NO tienen pantalla en ninguna app; solo se pueden poner por API.**

Evidencia:
- Modelo: `infrastructure/database/models/TenantModel.ts:26-40` guarda `pubKey`, `eventsKey`, `integrityKey`, `isTest`.
- La app móvil solo conoce `enableOnlinePayments` y `activeProvider` (`mobile/lib/features/tenant_admin/domain/models/tenant_config_model.dart:174-207`); no hay campos para las llaves.
- Se pueden escribir mandando `config.payments.wompi` en `PUT /api/tenant/me` (admin del club, `routes/tenant.ts:31`, `TenantAdminController.ts:100-110`) o `PUT /api/admin/tenants/:id` (super admin, `routes/admin.ts:29`, `SuperAdminController.ts:182`). Ninguno valida el contenido (se pasa `req.body.config` tal cual).
- No hay script que las cargue (`backend/scripts/`: solo seeds de tenant, sin Wompi). Ruta de pruebas `routes/test.ts:9` `simulate-wompi-payment` existe en el código (revisar que no quede activa en producción; AGENTS.md prohíbe rutas de debug).
- Las llaves privadas también se devuelven en `GET /api/tenant/me` (`TenantAdminController.ts:66`, `config: tenant.config`).

Riesgo: el club no puede activar cobros por sí solo; alguien técnico debe llamar la API o editar la base. Además `integrityKey`/`eventsKey` se guardan y se devuelven en claro, y config sin validar permite datos erróneos.

Arreglo: `008-cobros-online-autoservicio` (pantalla de llaves, validación Zod, no devolver secretos, prueba de conexión). Revisar `routes/test.ts` en `001-seguridad-permisos`.

## 8) ¿Facturación y ganancias coinciden entre pantallas?

**Respuesta: No. Cada pantalla suma distinto.**

| Pantalla | Dónde | Qué cuenta |
|---|---|---|
| Admin, métricas | `TenantAdminController.ts:1189-1208` | Pagos `paid`, sin `wallet`. Todo el tiempo. |
| Admin, ingresos del período | `TenantAdminController.ts:1295-1315` | Pagos `paid` sin `wallet` en el rango, MÁS el precio de reservas `completed` sin pago (devengado). |
| Profesor, ganancias | `ProfessorDashboardController.ts:499-547` | TODOS los pagos del profesor (sin filtrar estado: incluye `pending` y `cancelled`; incluye `wallet`), por `createdAt`; total sin filtro de club. |
| Profesor, analítica | `AnalyticsController.ts:377-397` | Pagos `paid` (incluye `wallet`) MÁS reservas `completed` sin pago. El periodo anterior (`:440`) suma todos los pagos sin filtrar estado, así el "% de cambio" es incoherente. Desglose y tendencia (`:726, :837`) tampoco filtran estado. |
| Super admin | `SuperAdminController.ts:333-335` | Suma TODOS los pagos de todos los clubes, sin estado ni excluir `wallet`. |
| Estudiante, "total gastado" | `StudentDashboardController.ts:276-314` (por club, solo `paid`) vs `:348-361` (todos los estados y clubes) | Dos cálculos distintos en dos endpoints. Incluye `wallet`. |

Estados posibles: `pending`, `paid`, `cancelled` (`PaymentModel.ts:11`); el default es `paid`.

Riesgo: el profesor ve ganancias infladas (cuenta pendientes y cancelados), el admin ve otra cifra por el devengado, el super admin suma recargas y uso de saldo dos veces. El dueño y el profesor no pueden conciliar.

Arreglo: `005-trazabilidad-de-dinero` (definir una sola regla: qué es "cobrado" y qué es "devengado", excluir `wallet`, un servicio único de cálculo) y `010-resumen-y-reportes-club`.

## 9) ¿La landing tiene botón para ingresar a la app?

**Respuesta: Sí, pero mal rotulado.**

Evidencia: `landing/src/app/core/layout/header/header.html:25` (escritorio) y `:65` (móvil) enlazan a `https://tennis-management-fcd54.web.app` con el texto "Acceso Administrativo", gris y discreto. El botón principal es "Solicitar Demo" (`#contact`). Dirección escrita fija en el HTML.

Riesgo: alumnos y profesores no entienden que es su puerta de entrada; solo parece para administradores.

Arreglo: `002-acceso-y-registro` (botón "Ingresar" visible, URL de la app en configuración de entorno).

## 10) ¿Existe borrar cuenta y exportar datos?

**Respuesta: No. Ni pantalla ni endpoint.**

Evidencia: búsqueda de `deleteAccount`, `eliminar cuenta`, `deleteUser`, exportar datos en `mobile/lib` y `backend/src`: sin resultados. Las rutas de auth (`routes/auth.ts`, `routes/firebaseAuth.ts`) no tienen DELETE. Solo la política de privacidad de la landing promete el derecho (`landing/src/app/features/legal/privacy/privacy.component.ts:35-36`: "acceder, rectificar o eliminar... contacte con nosotros"), y esa política solo habla de datos del formulario de contacto, no de la app.

Riesgo: incumple Ley 1581 (Colombia, habeas data) y las reglas de Apple/Google, que exigen borrar cuenta dentro de la app; puede bloquear la publicación en tiendas. Hay que decidir qué pasa con reservas y pagos históricos (anonimizar en vez de borrar).

Arreglo: spec nueva "privacidad y datos del usuario" (borrar/anonimizar cuenta incluyendo Firebase, exportar datos, política actualizada). Relacionada con `001-seguridad-permisos` y `002-acceso-y-registro`.
