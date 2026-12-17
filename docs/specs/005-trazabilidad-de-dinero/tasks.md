# Tareas 005

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/005-trazabilidad-de-dinero` (o `fix/005-trazabilidad-de-dinero`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Done. Rama: `feature/005-trazabilidad-de-dinero`. Dependencia 004 cumplida.

1. db-schema-designer: modelo `BalanceMovement` (append-only) y campos `collectedBy/note` en Payment. Files: `infrastructure/database/models/BalanceMovementModel.ts`, `PaymentModel.ts`, repositorio. Done: índices definidos, tsc ok.
2. api-contract-writer: contrato y Zod de movimientos, ajuste con motivo, cobro con método/nota, ganancias cobrado/pendiente. Files: `application/dtos/`, rutas `tenant.ts` y student. Done: contrato en docs.
3. backend-implementer: `BalanceService` registra movimientos en recarga, cobro, reembolso y ajuste; `calculateBalance` suma los `adjustment` para que el ajuste manual no se pierda. Files: `BalanceService.ts`, `TenantAdminController.ts` (`updateStudentBalance`, `confirmBooking`, `confirmManualPayment`), `CancelBookingUseCase.ts`, `MongoCancellationRepositories.ts`. Done: test de que un ajuste sobrevive a una reserva posterior; tests unit pasan.
3b. backend-implementer: script de apertura con modo informe (sin escritura) que lista saldos descuadrados. Se aplica solo tras la decisión del dueño. Files: `backend/src/scripts/`. Done: idempotente, con tests.
4. backend-implementer: ganancias del profesor solo cobrado + pendiente; misma definición que admin (función compartida). Files: `ProfessorDashboardController.ts:499-560`, `TenantAdminController.ts:1196`. Done: tests de ambas cifras iguales.
4b. backend-implementer: crear `MoneyReportService` y migrar admin, profesor, analítica, super admin y alumno a él. Files: `application/services/MoneyReportService.ts`, los controladores citados en design. `MoneyReportService` expone también `studentCredit` (saldo a favor de alumnos). Done: test de que devolver a saldo no baja cobrado y sube `studentCredit`; test de paridad (mismos datos, misma cifra en las cinco vistas), test de exclusión de `pending`/`cancelled`/`wallet`, periodo anterior coherente; tsc, lint y tests pasan.
5. flutter-implementer: historial de saldo, formulario de cobro, tarjetas de ganancias. Done: analyze y format limpios.
6. flutter-test-generator: tests de listas y formulario.
7. security-auditor: acceso por tenant, inmutabilidad del ledger, validación de motivo.
8. code-reviewer: revisar el PR completo. Done: sin bloqueantes.
