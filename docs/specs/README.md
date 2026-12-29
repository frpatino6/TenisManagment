# Specs de Tennis Management (CourtHub)

Origen: `docs/product-review/INFORME.md`. Prioridad según `docs/strategy/handoffs/2026-12-10-priorizacion-informe-producto.md`. Decisiones del dueño (propuestas): `docs/strategy/decisiones-del-dueno.md`.

Solo el dueño cambia una spec a `Status: Approved`. Los agentes no empiezan una spec que no esté aprobada.

| Id | Título | Ola | Estado | Prioridad | Esfuerzo |
|---|---|---|---|---|---|
| 001 | Seguridad y permisos | 1 | Done | Piloto | M |
| 002 | Acceso y registro | 1 | Done | Piloto | M |
| 003 | Limpieza de pantallas a medias | 1 | Done | Piloto | S |
| 004 | Cancelación y reembolsos (mínimo) | 2 | Done | Piloto | M |
| 005 | Trazabilidad de dinero (mínimo) | 2 | Done | Piloto | M |
| 006 | Avisos y recordatorios (mínimo) | 2 | Done | Piloto | M |
| 007 | Gestión de canchas (fase A mínima, fase B calendario) | 3 | Done | Piloto (fase A) | M |
| 008 | Cobros online de autoservicio (Wompi) | 3 | Done | Pospuesta | M |
| 009 | Confianza en ranking y torneos | 3 | Approved | Pospuesta | M |
| 010 | Resumen y reportes del club | 3 | Approved | Pospuesta | M |
| 011 | Panel del dueño | 4 | Done | Pospuesta | M |
| 012 | Planes y suscripción | 4 | Draft | Pospuesta (hasta 3 clubes pagando) | M |
| 013 | Alta guiada de club | 4 | Approved | Piloto | M |
| 014 | Multideporte | 4 | Draft | Pospuesta (validar con 5 clubes) | L |
| 015 | Reservas recurrentes y lista de espera | 5 | Approved | Pospuesta | L |
| 016 | Jugar con otros (pádel) | 5 | Draft | Pospuesta | L |
| 017 | Clases grupales con cupo | 5 | Approved | Pospuesta | M |
| 018 | Rol de recepción | 5 | Draft | Pospuesta | M |
| 019 | Mejoras para el estudiante | 5 | Approved | Pospuesta | M |
| 020 | Suspensión de club | Hallazgos | Approved | Piloto | M |
| 021 | Privacidad y datos del usuario | Hallazgos | Approved | Obligatoria antes de tiendas | L |
| 022 | Alta simple de estudiantes y clientes | Hallazgos | Done | Piloto | M |

Piloto: 001, 002, 003, 004, 005, 006, 007 (fase A), 011 y 022 en Done. Spec 008 (pospuesta) en Done. 009, 010, 013, 015, 017, 019, 020 y 021 en Approved y listas para implementar (orden recomendado: 020 → 009 → 010 → 013 → 015 → 017 → 019 → 021). 012, 014, 016 y 018 pospuestas con decisiones registradas (Draft a propósito). Agente `product-owner` adaptado en `.opencode/agents/product-owner.md` para decisiones de producto.

Nota: la tarea 0 de 002 (hotfix de `/firebase/register`, rama `fix/002-firebase-register`) se aprueba y despliega aparte, sin esperar el resto de 002.

## Reglas de trabajo por spec

- Una rama por spec, creada desde `main` actualizado: `feature/NNN-slug` (o `fix/NNN-slug`). Nunca se trabaja en `main`.
- Ninguna spec se empieza sin `requirements.md` en `Status: Approved` (lo cambia solo el dueño).
- Sin commit, push ni merge sin que el dueño lo pida. El agente implementador abre el PR; `code-reviewer` revisa; el dueño hace el merge.
- Si la spec toca backend, subir `version` en `backend/package.json` en un commit aparte antes del deploy.
