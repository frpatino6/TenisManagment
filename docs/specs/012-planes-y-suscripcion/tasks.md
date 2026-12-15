# 012 Planes y suscripción: tasks

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/012-planes-y-suscripcion` (o `fix/012-planes-y-suscripcion`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft. Pospuesta hasta tener 3 clubes pagando; respuestas por defecto anotadas en requirements (propuesta, pendiente de confirmar por el dueño).

1. db-schema-designer: campos de suscripción en tenant y colección de pagos; plan de migración. Hecho cuando: esquema e índices revisados.
2. api-contract-writer: contrato y Zod de las rutas de suscripción.
3. backend-implementer: función de estado, casos de uso, tests; la suspensión efectiva por falta de pago se hace en 020-suspension-de-club (aquí solo guardia provisional de reservas). Hecho cuando: tsc, lint y tests afectados pasan.
4. flutter-implementer: vista en panel del dueño y banner del administrador.
5. flutter-test-generator: tests de lógica y widgets.
6. backend-implementer: test de borde de vencimiento (día 7 de gracia bloquea reservas nuevas y no borra datos). Hecho cuando: test pasa.
6b. security-auditor: permisos y migración.
7. code-reviewer: revisión del PR.
