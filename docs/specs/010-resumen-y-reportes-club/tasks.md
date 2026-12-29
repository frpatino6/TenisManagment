# 010 Tareas

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/010-resumen-y-reportes-club` (o `fix/010-resumen-y-reportes-club`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Approved. Rama: `feature/010-resumen-y-reportes-club`. Bloqueada por 005 (cifra única de dinero) y 007 (bloqueos) para v2.

v1
1. api-contract-writer: contrato de `day-summary`.
2. backend-implementer: `GetDaySummary` + ruta + tests; usa `MoneyReportService` (005), sin fórmula propia. Done: test de paridad con `/metrics` y `/analytics/overview` (mismos datos, mismo cobrado y por cobrar), pagos `pending`/`cancelled`/`wallet` excluidos de cobrado; test de que `studentCredit` sale aparte y coincide con 005. **DONE 2026-12-29**
3. flutter-implementer: tarjeta de resumen del día. **DONE 2026-12-29**
4. flutter-test-generator: tests de la tarjeta. **DONE 2026-12-29**

v2
5. api-contract-writer: contratos de ocupación y exportar.
6. backend-implementer: ocupación + exportar CSV + tests; total de cobrado del CSV igual al del resumen (test de paridad).
7. flutter-implementer: pantalla de ocupación y exportar.
8. flutter-test-generator: tests de v2.
9. security-auditor: permisos, límites, inyección en CSV.
10. code-reviewer: revisión del PR (una al cerrar v1 y otra v2).
