# 009 Confianza en ranking y torneos

Status: Approved
Prioridad: Alta en el informe; el CEO recomienda POSPONER (ocultar o neutralizar el ranking en el piloto). Esfuerzo M.

## Problema
- `POST /api/matches` (`presentation/routes/match*.ts:24`) solo exige estar autenticado; `RecordMatchResultUseCase` guarda el partido y actualiza el ranking al instante (líneas 31-56) sin confirmación del rival. Cualquiera puede registrar resultados falsos y mover puntos.
- El modelo `Match` no tiene estado de validación (`MatchModel.ts`).
- Los resultados de torneo llaman al ranking directamente (`RecordTournamentMatchResultUseCase.ts:123`). El rol del que registra se revisa en 001.

- Verificado (`verificaciones-1-5.md` punto 4): `routes/tournament.ts` solo usa `firebaseAuthMiddleware` + `extractTenantId`, sin revisión de rol; `TournamentController.ts` y los casos de uso (`CreateTournamentUseCase`, `UpdateTournamentUseCase`, `GenerateGroupsUseCase`, `RecordTournamentMatchResultUseCase`, `DeleteBracketUseCase`) no leen el rol; `GetTournamentUseCase.ts:11` busca por id sin filtrar por club. Cualquier alumno logueado puede crear/editar torneos, generar grupos, borrar llaves o cargar resultados. Se corrige aquí (con la guardia general de 001), no se deja solo a 001.

## Objetivos
Que los puntos de ranking solo cambien con resultados confirmados.

## Fuera de alcance
Cambiar la fórmula de puntos, antifraude avanzado, ranking entre clubes.

## Criterios de aceptación (según propuesta del CEO, pendiente de decisión 5)
1. WHEN un jugador registra un partido amistoso, THE SYSTEM SHALL guardarlo como "pendiente de confirmación" sin cambiar el ranking.
2. WHEN el rival confirma, THE SYSTEM SHALL marcar confirmado y aplicar los puntos una sola vez.
3. WHEN el rival rechaza, THE SYSTEM SHALL marcar disputado y no aplicar puntos.
4. WHEN pasan 48 horas sin respuesta, THE SYSTEM SHALL notificar al administrador del club para que valide o rechace (Propuesta del CEO: lo valida el club).
5. WHEN quien registra no es uno de los dos jugadores ni administrador/profesor autorizado, THE SYSTEM SHALL rechazar.
6. WHEN un resultado de torneo lo registra el organizador autorizado, THE SYSTEM SHALL aplicarlo sin pedir confirmación del rival.
7. WHEN se confirma el mismo partido dos veces, THE SYSTEM SHALL aplicar los puntos solo una vez.
8. WHEN existían partidos antiguos sin estado, THE SYSTEM SHALL tratarlos como confirmados.

9. WHEN un usuario sin rol administrador del club crea, edita, borra, genera grupos/llaves, mueve/intercambia participantes, bloquea grupos, avanza de fase o registra resultados de un torneo, THE SYSTEM SHALL responder 403. (Corregido por el PO el 2026-12-28: solo `tenant_admin`; el texto anterior decía "administrador o profesor" y contradecía el criterio 4 de 001. Inscribirse a un torneo no es mutación de admin.)
10. WHEN un usuario consulta o edita un torneo de otro club, THE SYSTEM SHALL responder 404 (consulta por id y `tenantId`).
11. WHEN un alumno consulta torneos de su club, THE SYSTEM SHALL permitir solo lectura.

## Decisiones del PO (2026-12-28)
- Confirma el rival; si no responde en 48 h, valida el club. La implementación actual usa 7 días; se alinea a 48 h.
- Tras 48 h valida solo el administrador del club (`tenant_admin`); se le avisa por correo y ve una bandeja "Partidos por validar" en su inicio. El profesor no arbitra en v1.
- Antes de 48 h solo resuelve el rival. Desde las 48 h el admin puede confirmar o rechazar pendientes vencidos; el rival puede seguir confirmando o rechazando mientras el partido siga pendiente. Gana la primera acción atómica.
- El rechazo se guarda como `disputed` (sustituye a `rejected`). Los partidos sin estado se tratan como `confirmed`; script de migración `rejected → disputed`, sin estado → `confirmed`.
- Mutaciones de torneos: solo `tenant_admin` (ver criterio 9 corregido). El filtro por club se aplica también en los casos de uso; otro club responde 404.
- No se recalcula el ranking histórico.
- En el piloto el ranking se oculta con bandera por club (decisión 5 vigente) hasta implementar la confirmación.
