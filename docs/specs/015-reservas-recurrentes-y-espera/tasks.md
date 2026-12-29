# 015 - Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/015-reservas-recurrentes-y-espera` (o `fix/015-reservas-recurrentes-y-espera`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Approved

1. **db-schema-designer**: Campo `seriesId` en Booking y modelo WaitlistEntry con indices. Archivos: BookingModel.ts, nuevo WaitlistEntryModel.ts, entidades. Hecho cuando: Esquema revisado, indices definidos.
2. **api-contract-writer**: Contratos y esquemas Zod de serie y espera. Archivos: presentation/routes/student.ts, nuevo schema. Hecho cuando: Contrato documentado.
3. **backend-implementer**: Casos de uso de serie y cancelacion de fecha/serie con pruebas. Archivos: application/, domain/. Hecho cuando: Pruebas de la serie pasan.
4. **backend-implementer**: Lista de espera y aviso al liberarse con pruebas. Archivos: application/, domain/. Hecho cuando: Pruebas pasan, un solo aviso por liberacion.
5. **flutter-implementer**: Pantalla de reserva con opcion repetir, cancelar serie y boton de espera. Archivos: mobile/lib/features/student/. Hecho cuando: flutter analyze limpio.
6. **flutter-test-generator**: Pruebas de las pantallas nuevas. Archivos: mobile/test/features/student/. Hecho cuando: Pruebas pasan.
7. **security-auditor**: Revisar aislamiento por club y abuso de la espera. Archivos: backend/src. Hecho cuando: Informe sin bloqueantes.
8. **code-reviewer**: Revision del PR. Archivos: PR. Hecho cuando: Sin bloqueantes.
