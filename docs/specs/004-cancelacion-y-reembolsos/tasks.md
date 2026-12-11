# Tareas 004

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/004-cancelacion-y-reembolsos` (o `fix/004-cancelacion-y-reembolsos`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Rama: `feature/cancelacion-y-reembolsos`. Orden estricto; una tarea por agente.

1. db-schema-designer: campos `cancellationPolicy` en config del club y `cancelledBy/cancelledAt/refundedAmount` en reservas. Files: `backend/src/infrastructure/database/models/TenantModel.ts`, `BookingModel.ts`, `domain/entities/Booking.ts`. Done: tsc ok, campos opcionales, sin migración.
2. api-contract-writer: Zod y contrato de los 4 endpoints. Files: `application/dtos/`, `presentation/routes/student*.ts`, `tenant.ts`. Done: contrato documentado en docs, errores 403/404/409.
3. backend-implementer: `evaluateCancellation` + `CancelBookingUseCase` (idempotente, reembolso vía BalanceService) + tests unit. Files: `application/use-cases/`, `domain/`, `application/services/BalanceService.ts`. Done: tests de borde y doble cancelación pasan.
4. backend-implementer: conectar rutas estudiante/admin/profesor al caso de uso; multa como pendiente con tenantId; eliminar TODO `cancelClass`. Files: `TenantAdminController.ts`, `ProfessorDashboardController.ts`, rutas. Done: tsc, lint y tests tocados pasan.
5. flutter-implementer: diálogo de cancelación con vista previa y ajuste de plazo para admin. Files: `my_bookings_screen.dart`, feature admin config. Done: analyze y format limpios.
6. flutter-test-generator: tests del diálogo y del provider. Done: tests nuevos pasan.
7. security-auditor: revisar propiedad, idempotencia y reembolso. Done: informe sin críticos.
8. code-reviewer: revisar el PR completo. Done: sin bloqueantes.
