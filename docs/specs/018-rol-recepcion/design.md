# 018 - Diseno

Status: Draft
Dependencias: 001, 005, 007

- Modelo: nuevo valor `receptionist` en el rol de `AuthUserModel` y en `TenantService` (linea 43); cuenta ligada a un solo tenant.
- Capas: middleware de permisos por rol con lista explicita de rutas admin permitidas (lista blanca, no negra); enrutador de la app con guardia por rol (spec 001 deja el control de roles listo).
- API (propuesta): POST /admin/receptionists, PATCH /admin/receptionists/:id/status; reutiliza endpoints de reservas/cobro/bloqueo con permiso ampliado a recepcion.
- Seguridad: todo cambio de roles necesita auditoria; el rol nunca viene del cliente en el registro; revisar que ninguna ruta admin quede abierta por omision.
- Pruebas: matriz rol x ruta completa.
- Depende de 001 (control de roles), 005 (autor de cobros), 007 (reservar y bloquear desde admin).

Nota: todo lo marcado como propuesta o API propuesta queda sujeto a aprobacion del dueno.
