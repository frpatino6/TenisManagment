# 005 Trazabilidad de dinero (versión mínima)

Status: Done
Ola: 2 (Fase A). Esfuerzo: M.

## Problema
- Ajuste manual de saldo sin rastro: `PATCH /api/tenant/students/:id/balance` (`presentation/routes/tenant.ts:67`, `updateStudentBalance`). No guarda quién, cuándo ni por qué.
- Cobro manual de un toque (`TenantAdminController.ts` `confirmBooking` ~1888-2015; revisar también `confirmManualPayment` ~428): no pide método ni nota; el pago queda con descripción fija "Pago confirmado por admin".
- Ganancias del profesor suman todo `Payment` del profesor sin filtrar estado (`ProfessorDashboardController.ts:520-560`), así que incluyen pendientes y cancelados.
- Dos cifras de facturación: la del admin sí filtra `status: 'paid'` y excluye `wallet` (`TenantAdminController.ts:1196-1203`); la del profesor no. Pueden no coincidir.
- El saldo existe como valor calculado y como campo cacheado (`BalanceService.ts`, `StudentTenant.balance`); un ajuste manual se pierde (verificado): `updateStudentBalance` (`TenantAdminController.ts` ~2615) solo cambia `StudentTenant.balance`, `calculateBalance` no lo tiene en cuenta y el siguiente `syncBalance` lo sobrescribe.

- Verificado (`docs/product-review/verificaciones-6-10.md` punto 8): hay seis cálculos distintos. Admin métricas `TenantAdminController.ts:1189-1208` (paid sin wallet); admin ingresos del período `:1295-1315` (paid sin wallet MÁS devengado de reservas `completed` sin pago); profesor ganancias `ProfessorDashboardController.ts:499-547` (todos los estados, incluye wallet); profesor analítica `AnalyticsController.ts:377-397` (paid con wallet + completadas; periodo anterior `:440` sin filtro de estado, el % de cambio es incoherente; desglose y tendencia `:726, :837` sin filtro); super admin `SuperAdminController.ts:333-335` (todo, suma recargas y uso de saldo dos veces); alumno `StudentDashboardController.ts:276-314` vs `:348-361` (dos cálculos).

## Definición única (decidida en Ronda 2; propuesta, pendiente de confirmar por el dueño)
- Estados contables de `Payment` (`pending|paid|cancelled`, `PaymentModel.ts:11`): solo `paid` cuenta como cobrado; `pending` cuenta como "por cobrar"; `cancelled` no cuenta.
- Cobrado (ingreso real) = `status: paid` y `method != wallet`. El uso de saldo (`wallet`) no es ingreso: el dinero se contó en la recarga. Recargas cuentan al ser `paid`.
- Saldo a favor de alumnos = suma de saldos positivos del club (lo que el club debe); se muestra aparte, nunca se suma a cobrado. Devolver a saldo (004) no baja lo cobrado. Confirmado: "devolver a saldo" no resta ingreso del club. Excepción: el profesor deja de ganar la clase devuelta (ya ocurre: al devolver se quita `professorId` del pago), así que su "cobrado" baja aunque el del admin no.
- Por cobrar = pagos `pending` más devengado (reservas `completed` sin pago `paid`), siempre mostrado aparte de "cobrado", nunca sumado.
- Gastado por el alumno = dinero entregado: pagos `paid` con método distinto de `wallet` (recargas y pagos directos), por club; un solo cálculo para ambos endpoints.
- Ganancias del profesor = pagos `paid` con su `professorId`, incluido `wallet` (una clase pagada con saldo sí le cuenta; las recargas no tienen profesor). Por eso su cifra puede diferir de "cobrado" del admin. La analítica del profesor usa esta misma definición.
- Periodo por `paidAt`/fecha de pago (si no existe, `createdAt` documentado); mismo rango para periodo actual y anterior.
- Un servicio único (`MoneyReportService`) usado por admin, profesor, analítica, super admin y alumno; ningún controlador agrega pagos por su cuenta.

## Objetivos
- Todo movimiento de saldo deja un registro: quién, cuándo, cuánto, motivo, tipo.
- Cobro manual con método y nota obligatorios.
- Una definición única de "cobrado" para admin y profesor, con "por cobrar" aparte.

## No objetivos
- Contabilidad completa, conciliación bancaria, exportar a Excel (010), panel del dueño (011), reembolsos a tarjeta.

## Criterios de aceptación
- WHEN un admin ajusta el saldo de un estudiante, THE SYSTEM SHALL exigir motivo y guardar un movimiento con admin, fecha, monto, saldo antes y después.
- WHEN se recarga, se gasta, se devuelve (004) o se ajusta saldo, THE SYSTEM SHALL registrar un movimiento del tipo correspondiente.
- WHEN un admin cobra una reserva manualmente, THE SYSTEM SHALL exigir método (efectivo/transferencia) y permitir nota, y guardar quién confirmó.
- WHEN un admin o estudiante consulta el historial, THE SYSTEM SHALL mostrar los movimientos del club correspondiente, más recientes primero y paginados.
- WHEN el profesor consulta ganancias, THE SYSTEM SHALL sumar solo pagos con estado cobrado y mostrar "por cobrar" por separado.
- WHEN admin y profesor consultan el mismo periodo, THE SYSTEM SHALL aplicar a cada uno su definición (cobrado del club y ganancias del profesor) desde el mismo servicio; las clases devueltas no cuentan para el profesor.
- WHEN un admin ha ajustado un saldo, THE SYSTEM SHALL conservar el ajuste en los recálculos posteriores.
- WHEN el club no tiene pago en línea activo, THE SYSTEM SHALL permitir reservar sin saldo suficiente (queda por cobrar); con pago en línea activo SHALL exigir saldo.
- WHEN el alumno consulta su historial, THE SYSTEM SHALL mostrar todos sus movimientos (recargas, usos, devoluciones, ajustes con motivo y apertura), sin el nombre del admin.
- WHEN se despliega la 005, THE SYSTEM SHALL crear un movimiento de apertura por alumno y club con saldo distinto de cero (también negativo).
- WHEN las pantallas de admin o super admin calculan "cobrado", THE SYSTEM SHALL contar solo pagos `paid` con método distinto de `wallet`, mediante el mismo servicio.
- WHEN existen pagos `pending` o `cancelled`, THE SYSTEM SHALL excluirlos de "cobrado"; los `pending` van a "por cobrar" y los `cancelled` a ninguna cifra.
- WHEN el super admin consulta ingresos totales, THE SYSTEM SHALL excluir `wallet` para no contar recarga y uso de saldo dos veces.
- WHEN la analítica compara el periodo actual con el anterior, THE SYSTEM SHALL aplicar el mismo filtro de estado y método a ambos periodos.
- WHEN el alumno consulta "total gastado" desde cualquiera de sus dos endpoints, THE SYSTEM SHALL devolver el mismo valor para el mismo club y rango.
- WHEN una reserva pagada se devuelve a saldo (004), THE SYSTEM SHALL mantener intacto "cobrado" y aumentar "saldo a favor de alumnos" por el mismo monto.
- WHEN el admin consulta el reporte de dinero, THE SYSTEM SHALL mostrar "saldo a favor de alumnos" por separado de "cobrado" y "por cobrar".
- WHEN un usuario pide movimientos de otro club o de otro estudiante, THE SYSTEM SHALL responder 403/404.
- WHEN existen movimientos históricos sin registro previo, THE SYSTEM SHALL no inventarlos; el historial empieza desde el despliegue. La apertura es una foto del saldo en ese momento, no un movimiento antiguo.

## Decisiones (dueño, 2026-12-17)
1. Saldo suficiente solo en clubes con pago en línea activo (comportamiento actual de `BookingService`); en los demás el saldo puede ser negativo.
2. El alumno ve su historial completo, solo de su club y sin el nombre del admin.
3. Sí hay movimiento de apertura por alumno con saldo distinto de cero.
4. Devolver a saldo no baja lo cobrado del club; el profesor deja de ganar la clase devuelta.
