# 017 - Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/017-clases-grupales-cupo` (o `fix/017-clases-grupales-cupo`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Approved

1. **db-schema-designer**: Campos de cupo en Schedule. Archivos: ScheduleModel.ts, Schedule.ts. Hecho cuando: Esquema aprobado.
2. **api-contract-writer**: Contrato de cupo e inscritos. Archivos: routes/professor.ts, student.ts. Hecho cuando: Contrato documentado.
3. **backend-implementer**: Inscripcion atomica y lista de inscritos con pruebas. Archivos: application/. Hecho cuando: Prueba de concurrencia pasa.
4. **flutter-implementer**: Cupo en el alta de horario, inscribirse y lista del profesor. Archivos: mobile/lib/features/. Hecho cuando: flutter analyze limpio.
5. **flutter-test-generator**: Pruebas de pantallas. Archivos: mobile/test/. Hecho cuando: Pruebas pasan.
6. **code-reviewer**: Revision del PR. Archivos: PR. Hecho cuando: Sin bloqueantes.
