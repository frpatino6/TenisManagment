# 013 Alta guiada de club: tasks

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/013-alta-guiada-club` (o `fix/013-alta-guiada-club`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Done

## Tareas completadas

### Backend
- [x] Modelo `TenantOnboarding` con pasos y estado de completitud
- [x] Caso de uso `GetOnboardingStatusUseCase` para calcular estado
- [x] Endpoint `GET /tenant/onboarding`
- [x] Guardia en `BookingService` para bloquear reservas en clubes incompletos
- [x] Error propio `TenantOnboardingIncompleteError` (403)
- [x] Migración para clubes existentes

### Frontend
- [x] Pantalla de onboarding con wizard de 5 pasos
- [x] Redirección automática desde home si el club está incompleto
- [x] Rutas protegidas con autenticación
- [x] Tests unitarios y de integración

### Documentación
- [x] Actualización de README y tasks

## Code Review
- [x] 4 bloqueantes corregidos: isComplete excluye professors, recalcula siempre, error propio 403, DI en BookingService

1. db-schema-designer: campo `onboarding` y migración de clubes existentes.
2. api-contract-writer: `GET /tenant/onboarding` y bloqueo de reservas en club incompleto.
3. backend-implementer: caso de uso, ruta, guardia de reservas, tests. Hecho cuando: tsc, lint y tests afectados pasan.
4. flutter-implementer: asistente y redirección, reutilizando formularios existentes.
5. flutter-test-generator: tests de pasos, retomar y omitir.
6. security-auditor: aislamiento por club.
7. code-reviewer: revisión del PR.
