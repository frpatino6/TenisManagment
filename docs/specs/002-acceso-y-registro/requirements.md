# 002 Acceso y registro

Status: Approved | Ola 1 | Esfuerzo: M | Origen: INFORME.md puntos 5 y 12

## Problema
- CRÍTICO (verificado, no probado contra el servidor): `POST /api/auth/firebase/register` (`routes/firebaseAuth.ts:12`) no exige token ni Zod y toma `role` y `firebaseUid` del cuerpo (`FirebaseAuthController.ts:197`); guarda `role: role` tal cual (`:244-249`) y el modelo acepta `super_admin` y `tenant_admin` (`AuthUserModel.ts:22`). Cualquiera puede crear una cuenta super admin conociendo el endpoint.
- La app usa el camino Firebase (`auth_service.dart:~510` -> `/firebase/register`), no `/api/auth/register`.
- Quien entra con Google siempre queda como alumno: `FirebaseAuthController.ts:114-119` crea `role: 'student'` por defecto; la app solo llama `/firebase/verify` (`auth_service.dart:41-88`) y nada cambia el rol después, aunque eligiera "profesor" (`register_screen.dart:607`, `login_screen.dart:377`).
- El botón de la landing (`landing/src/app/core/layout/header/header.html:25` escritorio, `:65` móvil) dice "Acceso Administrativo", es gris y discreto, y la URL `https://tennis-management-fcd54.web.app` está fija en el HTML. Alumnos y profesores no entienden que es su entrada.
- El administrador de un club nuevo no tiene forma clara de entrar (correo de activación pendiente). Sin esto no se puede dar de alta al club piloto. Existe `backend/scripts/seed-existing-tenants.ts` sin commitear; revisar si ayuda.
- Un profesor que se registra sin invitación no ve qué pasa.
- Hay dos caminos de registro (servidor propio `AuthController` y Firebase `FirebaseAuthController`) con reglas de contraseña distintas. Por verificar cuál usa producción.

## Objetivos
Poder dar de alta un club piloto y que cada persona entre con su rol correcto.

## Fuera de alcance
Registro abierto de profesores, alta guiada del club (013), más de un administrador.

## Propuesta (aprobada)
Profesores solo por invitación del club, como hoy. Si no hay invitación, se muestra "Pendiente de invitación del club".

## Criterios de aceptación
0. Tarea 0 (hotfix de `/firebase/register`, criterios 7 a 9) se aprueba, entrega y despliega por separado del resto de la spec, en PR aparte `fix/002-firebase-register`. Antes de desplegar: WHEN la app registra un usuario, THE SYSTEM SHALL recibir un token Firebase (verificar que la app lo envía); y revisar en la base si existen usuarios `super_admin` o `tenant_admin` que nadie creó (propuesta, pendiente de confirmar por el dueño).
1. WHEN una persona nueva entra con Google, THE SYSTEM SHALL preguntar si es estudiante o profesor antes de crear el perfil.
2. WHEN se crea un club nuevo, THE SYSTEM SHALL enviar al administrador un correo con enlace para crear su contraseña.
3. WHEN el enlace vence o se pierde, THE SYSTEM SHALL permitir reenviarlo.
4. WHEN un profesor entra sin invitación a ningún club, THE SYSTEM SHALL mostrar un mensaje claro "Pendiente de invitación" y no pantallas de alumno.
5. WHEN alguien se registra por cualquier camino, THE SYSTEM SHALL aplicar la misma regla de contraseña.
6. THE SYSTEM SHALL NOT permitir elegir rol administrador ni super administrador al registrarse.
7. WHEN `POST /api/auth/firebase/register` llega sin token Firebase válido, THE SYSTEM SHALL responder 401 y no crear usuario.
8. WHEN `POST /api/auth/firebase/register` trae un `role` distinto de `student` o `professor` (p. ej. `super_admin`, `tenant_admin`), THE SYSTEM SHALL responder 400 (Zod) y no crear usuario.
9. WHEN el token Firebase es válido, THE SYSTEM SHALL tomar `firebaseUid` y correo del token y NOT del cuerpo; si el `firebaseUid` del cuerpo no coincide, rechazar.
11. WHEN una cuenta existente se vincula por correo, THE SYSTEM SHALL exigir `email_verified` en el token Firebase.
12. WHEN un administrador pide reenviar la bienvenida de un club, THE SYSTEM SHALL generar y enviar un enlace nuevo.
10. WHEN la landing muestra el acceso a la app, THE SYSTEM SHALL mostrar un botón visible "Ingresar" (escritorio y móvil) cuya URL sale de la configuración de entorno, no del HTML.

## Decisiones (dueño, 2026-12-15)
- Exigir correo verificado (`email_verified`) al vincular una cuenta por correo.
- Contraseña: mínimo 8 caracteres con un número, configurada en Firebase.
- Correo de bienvenida con la plantilla de Firebase.
- Habrá botón para reenviar la bienvenida.
- Se acepta: app vieja sin registro Google hasta actualizar; quien elija "estudiante" por error no se invita como profesor.

## Decisiones (dueño, 2026-12-14)
- Profesores solo por invitación del club.
- Correos con Firebase Auth.
- La app usa el camino de registro Firebase.
