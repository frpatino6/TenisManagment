# 018 - Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/018-rol-recepcion` (o `fix/018-rol-recepcion`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft

1. **db-schema-designer**: Nuevo rol y cuenta de recepcion. Archivos: AuthUserModel.ts, TenantService.ts. Hecho cuando: Esquema aprobado.
2. **api-contract-writer**: Contrato de alta y permisos por ruta (matriz). Archivos: routes/admin.ts. Hecho cuando: Matriz documentada.
3. **backend-implementer**: Middleware de lista blanca, alta y desactivacion con pruebas. Archivos: presentation/middleware, application/. Hecho cuando: Matriz rol x ruta probada.
4. **flutter-implementer**: Menu y guardia de rutas para recepcion, alta desde admin. Archivos: mobile/lib/. Hecho cuando: flutter analyze limpio.
5. **flutter-test-generator**: Pruebas de guardia y menu. Archivos: mobile/test/. Hecho cuando: Pruebas pasan.
6. **security-auditor**: Auditar escalada de privilegios y rutas abiertas. Archivos: backend/src. Hecho cuando: Sin bloqueantes.
7. **code-reviewer**: Revision del PR. Archivos: PR. Hecho cuando: Sin bloqueantes.
