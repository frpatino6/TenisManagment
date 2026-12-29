# 013 Alta guiada de club: design

Status: Approved

## Capas
- Datos: en `TenantModel` agregar `onboarding { steps: { profile, hours, courts, pricing, professors }: boolean, completedAt? }`. Clubes existentes se marcan como completos (script de migración).
- Aplicación: `GetOnboardingStatusUseCase` que calcula pasos desde datos reales (hay canchas, horarios, precios) en vez de guardar banderas manuales, para que no se desincronice. Reusar `updateTenantConfig`, `updateOperatingHours`, `createCourt`, `inviteProfessor` ya existentes (`tenant.ts`); no crear endpoints de escritura nuevos.
- Ruta: `GET /tenant/onboarding` (solo tenant_admin).
- Flutter: feature `tenant_admin/onboarding` con pasos que reutilizan los formularios existentes; redirección al asistente mientras falte un paso obligatorio.

## Seguridad
Solo el administrador de su club; el estado se calcula con el club del token, nunca con un id enviado por el cliente.

## Pruebas
Cálculo del estado con cada combinación de datos, permisos, redirección Flutter, retomar paso.
