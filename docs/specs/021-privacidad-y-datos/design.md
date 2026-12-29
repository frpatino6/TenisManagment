# Diseño 021

Status: Approved

## Capas
- Casos de uso nuevos (`application/use-cases/`): `DeleteAccountUseCase`, `ExportUserDataUseCase`. Controlador delgado; repositorios existentes extendidos solo si falta una consulta por usuario.
- Servicio de anonimización por entidad (patrón estrategia): cada modelo con datos personales implementa su anonimizador; el caso de uso los orquesta. Añadir un modelo nuevo exige registrar su anonimizador (test que lo verifique).
- Firebase: borrar el usuario con firebase-admin (`auth().deleteUser(uid)`) al final, después de anonimizar en MongoDB. Si Firebase falla, el proceso es reintentable (idempotente) y el estado queda `pendingDeletion`.
- Orden: validar reglas de bloqueo (admin único, reservas futuras, saldo) -> anonimizar -> revocar sesiones -> borrar en Firebase -> auditar.

## Modelo de datos
- `AuthUserModel`: campos `deletedAt` y `anonymizedAt` opcionales; email reemplazado por un valor irreproducible (no reutilizable) y `firebaseUid` limpiado.
- Reservas y pagos: sin cambio de esquema; solo se anonimiza el usuario referenciado.
- Colección de auditoría sin datos personales (id interno, fecha, tipo). Reusar `AccessLogModel` si encaja. **Propuesta.**

## Contrato API
- `DELETE /api/users/me` (auth, reautenticación reciente): 200 `{ success, data: { status } }`; 409 si bloqueado (`LAST_ADMIN`, `FUTURE_BOOKINGS`, `BALANCE_PENDING`).
- `GET /api/users/me/export`: 200 JSON descargable; limitado por tasa (1 por hora) para evitar abuso.
- Zod para la confirmación (texto de confirmación). Formato estándar de respuesta de AGENTS.md.

## App (Flutter)
- Perfil/ajustes: "Descargar mis datos" y "Eliminar mi cuenta" con pantalla de confirmación, advertencias (saldo, reservas) y reautenticación con Firebase. Tras borrar: cerrar sesión local y volver al login.
- Textos neutros de deporte.

## Landing y legal
- Actualizar `privacy.component.ts` con datos de la app y cómo ejercer derechos; enlace a la política desde la app y fichas de tiendas. Texto validado por el dueño/abogado.

## Seguridad
- Solo el propio usuario sobre sus datos (el `userId` sale del token, nunca del body).
- Reautenticación reciente obligatoria; límite de tasa; sin datos personales en logs.
- La exportación nunca incluye datos de terceros (otros alumnos, mensajes de otros) salvo lo propio.
- Anonimización irreversible: pruebas de que no quedan email/nombre en ninguna colección.

## Pruebas
- Unit por anonimizador y por caso de uso (bloqueos, idempotencia, fallo de Firebase con reintento).
- Integración con mongodb-memory-server: tras borrar no queda dato personal; reservas y pagos siguen sumando igual en reportes.
- Exportación solo contiene datos propios.
- Flutter: flujo de confirmación y manejo de errores 409.
