# Specs de Tennis Management (CourtHub)

Origen: `docs/product-review/INFORME.md`. Prioridad según `docs/strategy/handoffs/2026-12-10-priorizacion-informe-producto.md`. Decisiones del dueño (propuestas): `docs/strategy/decisiones-del-dueno.md`.

Solo el dueño cambia una spec a `Status: Approved`. Los agentes no empiezan una spec que no esté aprobada.

| Id | Título | Ola | Estado | Prioridad | Esfuerzo |
|---|---|---|---|---|---|
| 001 | Seguridad y permisos | 1 | Draft | Piloto | M |
| 002 | Acceso y registro | 1 | Draft | Piloto | M |
| 003 | Limpieza de pantallas a medias | 1 | Draft | Piloto | S |
| 004 | Cancelación y reembolsos (mínimo) | 2 | Draft | Piloto | M |
| 005 | Trazabilidad de dinero (mínimo) | 2 | Draft | Piloto | M |
| 006 | Avisos y recordatorios (mínimo) | 2 | Draft | Piloto | M |
| 007 | Gestión de canchas (fase A mínima, fase B calendario) | 3 | Draft | Piloto (fase A) | M |
| 008 | Cobros online de autoservicio (Wompi) | 3 | Draft | Pospuesta | M |
| 009 | Confianza en ranking y torneos | 3 | Draft | Pospuesta | M |
| 010 | Resumen y reportes del club | 3 | Draft | Pospuesta | M |
| 011 | Panel del dueño | 4 | Draft | Pospuesta | M |
| 012 | Planes y suscripción | 4 | Draft | Bloqueada (decisión) | M |
| 013 | Alta guiada de club | 4 | Draft | Pospuesta | M |
| 014 | Multideporte | 4 | Draft | Bloqueada (decisión) | L |
| 015 | Reservas recurrentes y lista de espera | 5 | Draft | Pospuesta | L |
| 016 | Jugar con otros (pádel) | 5 | Draft | Bloqueada (decisión) | L |
| 017 | Clases grupales con cupo | 5 | Draft | Pospuesta | M |
| 018 | Rol de recepción | 5 | Draft | Pospuesta | M |
| 019 | Mejoras para el estudiante | 5 | Draft | Pospuesta | M |
| 020 | Suspensión de club | Hallazgos | Draft | Piloto | M |
| 021 | Privacidad y datos del usuario | Hallazgos | Draft | Pospuesta | L |

Orden recomendado para el piloto: 001, 002, 004, 005, 006, 007 (fase A), 003.

## Reglas de trabajo por spec

- Una rama por spec, creada desde `main` actualizado: `feature/NNN-slug` (o `fix/NNN-slug`). Nunca se trabaja en `main`.
- Ninguna spec se empieza sin `requirements.md` en `Status: Approved` (lo cambia solo el dueño).
- Sin commit, push ni merge sin que el dueño lo pida. El agente implementador abre el PR; `code-reviewer` revisa; el dueño hace el merge.
- Si la spec toca backend, subir `version` en `backend/package.json` en un commit aparte antes del deploy.
