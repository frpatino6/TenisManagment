# 016 - Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/016-jugar-con-otros-padel` (o `fix/016-jugar-con-otros-padel`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Pospuesta; respuesta por defecto de reparto anotada en requirements.

1. **db-schema-designer**: Participantes y estado abierto en Booking. Archivos: BookingModel.ts, Booking.ts. Hecho cuando: Esquema aprobado.
2. **api-contract-writer**: Contratos de invitacion, aceptacion y reservas abiertas. Archivos: routes/student.ts, schemas. Hecho cuando: Contrato documentado.
3. **backend-implementer**: Invitar, aceptar y dividir pago con pruebas. Archivos: application/, domain/. Hecho cuando: Pruebas pasan.
4. **backend-implementer**: Cancelacion con devolucion por jugador y reservas abiertas. Archivos: application/. Hecho cuando: Pruebas pasan, incluido el test de no llegar al mínimo (devolución a saldo).
5. **flutter-implementer**: Pantallas de invitar, responder y reservas abiertas. Archivos: mobile/lib/features/student/. Hecho cuando: flutter analyze limpio.
6. **flutter-test-generator**: Pruebas de las pantallas. Archivos: mobile/test/. Hecho cuando: Pruebas pasan.
7. **security-auditor**: Revisar cobros a terceros y acceso entre clubes. Archivos: backend/src. Hecho cuando: Sin bloqueantes.
8. **code-reviewer**: Revision del PR. Archivos: PR. Hecho cuando: Sin bloqueantes.
