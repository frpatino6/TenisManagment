# 009 Diseño

Status: Approved

## Estado actual (verificado)
- `application/use-cases/RecordMatchResultUseCase.ts:31-56`: guarda y aplica ranking en el mismo paso.
- `RecordTournamentMatchResultUseCase.ts:123`: llama a `rankingService.processMatchResult` si hay perdedor real.
- `MatchModel.ts`: sin `status`, `reportedBy`, `confirmedBy`.
- Ruta `POST /` con `firebaseAuthMiddleware, extractTenantId` únicamente.

## Roles en torneos (hallazgo verificado)
Mutaciones de `routes/tournament.ts:112-287` pasan por middleware de rol (admin/profesor del tenant) y `requireTenantAccess`; los casos de uso reciben el actor y revisan rol como defensa en profundidad; `GetTournamentUseCase` filtra por `tenantId`. Lectura abierta a miembros del club.

## Datos (propuesta)
`Match`: `status` (`pending|confirmed|disputed`, por defecto `confirmed` para datos viejos), `reportedBy`, `confirmedBy`, `confirmedAt`, `expiresAt`. Índice `{tenantId, status, expiresAt}`.

## Capas
- Aplicación: `RecordMatchResultUseCase` pasa a crear pendiente; nuevos `ConfirmMatchResult`, `DisputeMatchResult`, `ListPendingMatches`; tarea programada para vencimiento a 48 h que avisa al club (usa avisos de 006).
- `RankingService.processMatchResult` se llama solo al confirmar; idempotencia por `matchId`.
- Mobile (`features/matches`, `features/ranking`): bandeja "por confirmar", acciones confirmar/rechazar.

## Contrato (propuesta)
`POST /api/matches` devuelve pendiente; `PATCH /api/matches/:id/confirm`, `/dispute`; `GET /api/matches/pending`.

## Seguridad
Verificar que quien confirma es el rival registrado y del mismo tenant; anti doble confirmación; roles; registrar autor.

## Pruebas
Unit: alumno recibe 403 en cada mutación de torneo, profesor/admin pasan, torneo de otro club da 404; transiciones de estado, idempotencia, permisos, vencimiento, torneo sin confirmación. Mobile: bandeja.
