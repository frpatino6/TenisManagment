# 019 - Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/019-mejoras-estudiante` (o `fix/019-mejoras-estudiante`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Approved

1. **db-schema-designer**: Review y registro de reprogramacion. Archivos: models/, entidades. Hecho cuando: Esquema aprobado.
2. **api-contract-writer**: Contratos de calificar, recibo, reprogramar y borrar cuenta. Archivos: routes/student.ts, schemas. Hecho cuando: Contrato documentado.
3. **backend-implementer**: Calificar y recibo con pruebas. Archivos: application/. Hecho cuando: Pruebas pasan.
4. **backend-implementer**: Reprogramar con pruebas. Archivos: application/. Hecho cuando: Pruebas pasan.
5. **backend-implementer**: Borrar cuenta (anonimizar) con pruebas. Archivos: application/, Firebase admin. Hecho cuando: Pruebas pasan.
6. **flutter-implementer**: Pantallas de calificar, recibo, reprogramar y borrar cuenta. Archivos: mobile/lib/features/student/. Hecho cuando: flutter analyze limpio.
7. **flutter-test-generator**: Pruebas de pantallas. Archivos: mobile/test/. Hecho cuando: Pruebas pasan.
8. **security-auditor**: Auditar borrado, reautenticacion y propiedad de reservas. Archivos: backend/src. Hecho cuando: Sin bloqueantes.
9. **code-reviewer**: Revision del PR. Archivos: PR. Hecho cuando: Sin bloqueantes.
