# 014 Multideporte: tasks

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/014-multideporte` (o `fix/014-multideporte`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Pospuesta hasta validar con 5 clubes (2 de pádel). Deporte por cancha y clase (propuesta, pendiente de confirmar por el dueño).

1. db-schema-designer: precio por tipo de cancha, catálogo de especialidades y valor por defecto para datos existentes.
2. api-contract-writer: contrato de precios por tipo y especialidades.
3. backend-implementer: resolver de precio y su uso en reservas, tests (incluye test de que el deporte se guarda por cancha y clase y que sin precio por tipo se usa el base).
4. flutter-implementer: textos neutros, filtro por deporte, pantalla de precios.
5. flutter-test-generator: tests de textos y precios.
6. code-reviewer: revisión del PR (landing neutral la revisa el dueño manualmente).
