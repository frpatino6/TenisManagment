# 009 Diseño

Status: Approved

## Estado actual (verificado al empezar la implementación)
- `RecordMatchResultUseCase.ts`: el alumno crea el partido `pending` con vencimiento a 7 días y sin ranking; admin/profesor lo crean `confirmed` y aplican ranking al instante.
- `ResolveMatchUseCase.ts` + `MongoMatchRepository.resolvePending`: el rival confirma o rechaza de forma atómica mientras no venza; si el ranking falla se reabre. Tras vencer no hay forma de resolverlo ni se avisa al club.
- `RecordTournamentMatchResultUseCase.ts`: llama a `rankingService.processMatchResult` si hay perdedor real (el organizador aplica sin confirmación del rival).
- `MatchModel.ts`: `status` (`pending|confirmed|rejected`, por defecto `confirmed`), `reportedBy`, `expiresAt`; sin `confirmedBy`, `confirmedAt` ni aviso al admin.
- `routes/tournament.ts`: mutaciones con `requireRole('tenant_admin')`; `requireTournamentInTenant` responde 403; `GetTournamentUseCase` no filtra por `tenantId`; los casos de uso de torneos no reciben actor ni verifican club.

## Roles en torneos (decisión del PO 2026-12-28)
- Solo `tenant_admin` muta torneos (crear, editar, generar llaves/grupos, mover/intercambiar, bloquear, avanzar, cargar resultados, borrar). Cualquier otro rol del club, incluido profesor, recibe 403.
- `enroll` sigue permitido a miembros del club.
- Lectura abierta a miembros del club. Un torneo de otro club o inexistente responde 404, por middleware y por filtro de `tenantId` en el caso de uso.
- Defensa en profundidad: cada caso de uso mutador recibe el actor, exige `tenant_admin` y verifica que el torneo/grupo/bracket es de su club.

## Datos
`Match`: `status` (`pending|confirmed|disputed`; ausente se trata como `confirmed`), `reportedBy`, `expiresAt` (48 h desde el reporte), `adminNotifiedAt`, opcionalmente `confirmedBy`/`confirmedAt`. Índice `{tenantId, status, expiresAt}`.
Migración (`backend/scripts/migrate-match-status.ts`): `rejected → disputed`, documentos sin `status` → `confirmed`.

## Capas
- Aplicación:
  - `RecordMatchResultUseCase`: alumno participante → `pending` con `expiresAt = now + 48 h`; `tenant_admin`/profesor → `confirmed` y ranking al instante; otros roles → 403.
  - `ResolveMatchUseCase`: rival (no `reportedBy`) resuelve mientras siga `pending`, aunque haya vencido; `tenant_admin` resuelve solo pendientes vencidos (`expiresAt <= now`) de su club. Confirmar aplica ranking una sola vez (transición atómica); rechazar guarda `disputed`; si falla el ranking se reabre.
  - `GetPendingMatchesUseCase`: pendientes del alumno como participante (sin corte por vencimiento).
  - `GetClubPendingMatchesUseCase`: pendientes vencidos del club para el admin (`scope=club`).
  - `NotifyExpiredMatchesUseCase` + job interno: reclama pendientes vencidos sin aviso (`adminNotifiedAt`) y envía correo al admin del club una sola vez; el partido sigue `pending` para que el admin lo valide.
- `RankingService.processMatchResult` se llama solo al confirmar; la idempotencia la garantiza la transición atómica `pending → confirmed` (un segundo confirm no encuentra nada y no suma).
- Mobile (`features/matches`, `features/ranking`): panel de pendientes del alumno (confirmar/rechazar) y bandeja "Partidos por validar" en el inicio del admin (solo si hay pendientes vencidos), con Confirmar/Rechazar.

## Contrato
- `POST /api/matches` → 201 `{ match, rankingChanges }` (`rankingChanges: null` si queda pendiente).
- `GET /api/matches/pending` → pendientes del alumno: `{ id, opponentName, iWon, score, canConfirm }`.
- `GET /api/matches/pending?scope=club` (solo `tenant_admin`) → pendientes vencidos del club: `{ id, winnerName, loserName, score, reportedByName, reportedAt, hoursWaiting }`.
- `POST /api/matches/:id/confirm` y `POST /api/matches/:id/reject` → 200 `{ match, rankingChanges }`; 403 rol no autorizado para la vía del club; 404 si no hay nada resoluble.
- `POST /api/internal/jobs/notify-expired-matches` (header `x-jobs-secret`, cron externo) → 200 con conteos.
- Torneos: mutaciones 403 a no admin; torneo de otro club 404.

## Seguridad
Quien confirma/rechaza debe ser el rival registrado (o `tenant_admin` para vencidos), del mismo tenant; transición atómica contra doble confirmación; rol verificado en middleware y caso de uso; autor registrado en el partido.

## Pruebas
Unit: alumno recibe 403 en cada mutación de torneo, admin pasa, torneo de otro club da 404; transiciones de estado, idempotencia, permisos, vencimiento a 48 h, aviso al club, torneo sin confirmación. Mobile: bandeja del alumno y del admin. Integración en emulador Android: flujo completo de la spec.
