# 010 Resumen y reportes del club

Status: Approved
Prioridad: Media; el CEO recomienda POSPONER (solo un resumen del día simple si el piloto lo pide). Esfuerzo M.

## Problema
Existen métricas generales (`GET /api/tenant/metrics`, `/analytics/overview`, `/reports/debts`; `presentation/routes/tenant.ts:52-54`), pero no un resumen del día, ni ocupación por cancha y hora, ni exportar. Además el informe detectó cifras de ganancias posiblemente distintas entre pantallas (se resuelve en 005; esta spec debe reutilizar esa cifra única).

Verificado: las cifras de facturación no coinciden entre pantallas (admin métricas vs ingresos del período con devengado, profesor, super admin, alumno; ver `docs/product-review/verificaciones-6-10.md` punto 8). Esta spec NO define fórmulas propias: consume `MoneyReportService` y la definición de cobrado/por cobrar/devengado de 005.

Fórmula cerrada (Ronda 2, confirmada por el PO 2026-12-28): 010 consume `MoneyReportService` de 005; cobrado = `paid` sin `wallet`; "saldo a favor de alumnos" se muestra aparte y nunca se suma a cobrado.

## Objetivos
1. Ver de un vistazo el día: reservas, canchas libres, cobrado y pendiente.
2. Ver ocupación por cancha y franja.
3. Exportar a archivo para contabilidad.

## Fuera de alcance
Reportes personalizados, envío automático por correo, comparación entre clubes (011).

## Criterios de aceptación
1. WHEN el administrador abre el resumen del día, THE SYSTEM SHALL mostrar reservas de hoy, horas libres, cobrado y pendiente usando la misma cifra que el reporte de dinero (005).
2. WHEN el administrador elige un rango, THE SYSTEM SHALL mostrar ocupación por cancha y por franja horaria (porcentaje de horas reservadas sobre horas abiertas, descontando bloqueos de 007).
3. WHEN el administrador pide exportar, THE SYSTEM SHALL entregar un archivo CSV del rango con reservas y pagos.
4. WHEN el rango es muy grande, THE SYSTEM SHALL limitar o paginar para no saturar el servidor.
5. WHEN el resumen, `/metrics`, `/analytics/overview` o el CSV muestran "cobrado" o "por cobrar" del mismo rango, THE SYSTEM SHALL mostrar valores idénticos, calculados solo con `MoneyReportService` (pagos `paid` sin `wallet`; devengado aparte).
5a. WHEN el resumen o el CSV muestran dinero, THE SYSTEM SHALL incluir "saldo a favor de alumnos" como cifra separada, con el mismo valor que entrega 005.
5b. WHEN el CSV incluye pagos, THE SYSTEM SHALL incluir columna de estado y método, y su total de cobrado SHALL coincidir con el resumen.
5c. WHEN un usuario sin rol administrador pide estos datos, THE SYSTEM SHALL rechazar.
6. WHEN no hay datos en el rango, THE SYSTEM SHALL mostrar estado vacío claro.

## Decisiones del PO (2026-12-28)
- v1 solo resumen del día; ocupación por cancha/franja y exportación van en v2.
- Exportación en CSV (no PDF).
- Fórmula de dinero según Ronda 2 punto 1 (`MoneyReportService`): cobrado = pagos `paid` sin `wallet`; "saldo a favor de alumnos" aparte y nunca sumado a cobrado.
- Zona horaria fija America/Bogota con `ClubTime`/`clubNow` (no hay campo por club).
