# 010 Diseño

Status: Approved

## Estado actual (verificado)
- Rutas: `presentation/routes/tenant.ts:52-54` (metrics, analytics/overview, reports/debts), implementadas en `TenantAdminController.ts` (`getAnalyticsOverview` ~línea 1130; cálculo de ingresos por "devengado" ~1288).
- La lógica está en el controlador; reutilizar y no duplicar la cifra de dinero (005).

## Cifra única (hallazgo verificado)
`getAnalyticsOverview` (`TenantAdminController.ts` ~1130) y el cálculo de ingresos del período (`:1295-1315`) mezclan cobrado y devengado. Migrar `/metrics`, `/analytics/overview`, `/reports/debts`, day-summary y CSV a `MoneyReportService` (005). Sin lógica de dinero propia en 010. Se consume también `studentCredit` (saldo a favor de alumnos) de 005, mostrado aparte.

## Capas
- Aplicación: casos de uso `GetDaySummary`, `GetOccupancyReport`, `ExportBookingsCsv`; consultas de agregación sobre `Booking`/`Payment` usando índices existentes (`BookingModel.ts:83-88`).
- Presentación: `GET /api/tenant/reports/day-summary`, `/reports/occupancy`, `/reports/export` (CSV, límite de rango).
- Mobile: tarjeta resumen en el inicio del administrador; pantalla de ocupación; botón exportar/compartir.
- Sin cambios de esquema salvo índices si la medición lo exige.

## Seguridad
Solo administrador del tenant; filtro por `tenantId`; límite de filas y rango; escapar celdas CSV contra inyección de fórmulas (`=`, `+`, `-`, `@`).

## Pruebas
Unit: paridad day-summary vs `/metrics` vs `/analytics/overview` vs total del CSV con los mismos datos (pagos en todos los estados y `wallet`); cálculo de ocupación (bloqueos, horario del club), cifras coherentes con 005, CSV escapado, permisos, rango vacío.
