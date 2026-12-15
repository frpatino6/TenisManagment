# 021 Privacidad y datos del usuario

Status: Draft
Ola: Hallazgos. Prioridad: Pospuesta mientras sea solo web y piloto; **obligatoria antes de publicar en tiendas** (Apple y Google exigen borrar la cuenta desde la app; verificar reglas vigentes antes de enviar). Esfuerzo: L.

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
- Borrado con gracia de 14 días reversible y luego anonimización. **Propuesta.**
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

## Preguntas 1 a 7: cerradas (Propuesta, pendiente de confirmar por el dueño; Ronda 2, punto 5)
1. Pagos: se conservan sin datos personales (nombre y correo anonimizados); el plazo exacto lo valida un contador (estimación: varios años, supuesto, por verificar).
2. Reservas futuras: no se puede borrar la cuenta hasta que terminen o el club las cancele.
3. Saldo a favor: bloquea el borrado hasta que sea 0 (el club devuelve por fuera y el admin lo ajusta).
4. Profesor: se desactiva y se avisa al club; sus clases pasadas quedan anonimizadas.
5. Gracia reversible de 14 días y luego anonimización.
6. Exportación: descarga directa.
7. Mensajes: se anonimizan.
- WHEN un usuario con reservas futuras o saldo a favor mayor que 0 pide borrar su cuenta THE SYSTEM SHALL rechazar con 409 y mensaje claro.
- WHEN un usuario confirma el borrado THE SYSTEM SHALL marcar la cuenta como pendiente 14 días y SHALL permitir revertirla en ese plazo; vencido el plazo SHALL anonimizar.
- WHEN se anonimiza una cuenta THE SYSTEM SHALL conservar los pagos sin nombre ni correo y anonimizar los mensajes.
- WHEN se borra la cuenta de un profesor THE SYSTEM SHALL desactivarlo, avisar al club y anonimizar sus clases pasadas.
- WHEN la app se publique en tiendas THE SYSTEM SHALL ofrecer borrar la cuenta desde la app.
