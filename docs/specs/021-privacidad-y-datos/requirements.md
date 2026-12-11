# 021 Privacidad y datos del usuario

Status: Draft
Ola: Hallazgos. Prioridad: Pospuesta (pero bloquea publicación en tiendas: revisar antes de publicar). Esfuerzo: L.

## Problema
- No existe borrar cuenta ni exportar datos, ni en la app ni en el servidor. Las rutas de auth (`routes/auth.ts`, `routes/firebaseAuth.ts`) no tienen DELETE.
- La política de privacidad promete acceso y eliminación (`landing/src/app/features/legal/privacy/privacy.component.ts:35-36`) pero solo cubre el formulario de contacto, no la app.
- Riesgo: Ley 1581 de Colombia (habeas data) y reglas de Apple y Google, que exigen borrar la cuenta desde la app.
- Datos personales hoy: `AuthUserModel` (email, nombre, `firebaseUid`), `StudentModel`, `ProfessorModel`, `StudentTenantModel`, `ProfessorTenantModel`, `BookingModel`, `PaymentModel`, `TransactionModel`, `MessageModel`/`ConversationModel`, `UserPreferencesModel`, `UserRankingModel`, `AccessLogModel`, y la cuenta en Firebase Auth.

## Objetivos
- El usuario borra su cuenta desde la app y se eliminan o anonimizan sus datos personales.
- El usuario exporta sus datos en un archivo legible.
- Reservas y pagos históricos se conservan de forma anónima para que el club no pierda su contabilidad.

## No objetivos
- Portal web de privacidad aparte, gestión de consentimientos, DPO.
- Borrado de datos de clubes (solo cuentas de personas).
- Asesoría legal: el texto de la política lo valida el dueño con un abogado.

## Propuesta (pendiente de confirmar por el dueño)
- Borrar = anonimizar, no eliminar filas históricas: reservas y pagos quedan con una referencia a "Usuario eliminado"; se eliminan email, nombre, teléfono, foto, mensajes, preferencias y token. **Propuesta.**
- Los pagos y movimientos se conservan el plazo contable exigido (a validar con el dueño). **Propuesta.**
- Borrado inmediato de acceso y anonimización en el mismo flujo; sin periodo de gracia de 30 días en v1. **Propuesta.**
- Exportación en JSON, generada bajo demanda. **Propuesta.**

## Criterios de aceptación
- WHEN un usuario autenticado confirma "Eliminar mi cuenta" (con reautenticación reciente), THE SYSTEM SHALL anonimizar sus datos personales, eliminar su usuario en Firebase Auth e invalidar sus sesiones.
- WHEN la cuenta se elimina, THE SYSTEM SHALL conservar reservas y pagos históricos sin datos identificables, con el nombre mostrado como "Usuario eliminado".
- WHEN el usuario tiene reservas futuras, THE SYSTEM SHALL cancelarlas con la regla de 004 antes de anonimizar, o bloquear el borrado con mensaje claro (pregunta 2).
- WHEN el usuario tiene saldo a favor en un club, THE SYSTEM SHALL avisar antes de confirmar que el saldo se pierde o se resuelve con el club (pregunta 3).
- WHEN un `tenant_admin` o `super_admin` solicita borrar su cuenta, THE SYSTEM SHALL bloquearlo si es el único administrador del club.
- WHEN el usuario solicita exportar, THE SYSTEM SHALL entregar un JSON con su perfil, reservas, pagos, saldos y preferencias, solo de sus propios datos.
- WHEN se repite la solicitud de borrado o exportación, THE SYSTEM SHALL ser idempotente.
- WHEN se elimina una cuenta, THE SYSTEM SHALL registrar un evento de auditoría sin datos personales.
- WHEN la política de privacidad se publica, THE SYSTEM SHALL describir los datos de la app, finalidades, plazos y cómo ejercer los derechos.

## Preguntas abiertas
1. Plazo de conservación de pagos (contable/tributario en Colombia) y base legal: validar con abogado o contador.
2. Reservas futuras: cancelar con reembolso a saldo (004) o impedir borrar hasta que terminen?
3. Saldo a favor: se pierde, se reembolsa por fuera de la app, o se bloquea el borrado?
4. El profesor eliminado: qué pasa con sus clases y horarios (desactivar vs anonimizar)? El club debe aprobar?
5. Periodo de gracia (reversible) antes del borrado definitivo, o inmediato?
6. Exportación: descarga directa o por correo (depende de 006)?
7. Los mensajes entre usuarios se borran o se anonimizan para el otro participante?
