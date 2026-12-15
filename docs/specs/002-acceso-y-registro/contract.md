# API Contract: 002 Acceso y registro

## Overview

Cubre los criterios 1, 2, 3, 4, 5 y 6. La tarea 0 (PR #164) es requisito previo: `/firebase/register` exige `Authorization: Bearer <idToken de Firebase>`, solo admite `student` o `professor` y toma uid y correo del token. No se redefine aquí.

Formato: estos endpoints ya responden sin envoltura (`{ accessToken, ... }` y `{ error }`). Se mantiene para no romper la app; solo se añaden campos y, en errores nuevos, `code`.

## Data Models

Sin cambios de esquema. No hace falta marca de "rol confirmado": el usuario no se crea hasta tener rol.

```ts
type SessionUser = {
  id: string;
  email: string;
  name: string;
  role: 'student' | 'professor' | 'tenant_admin' | 'super_admin';
  pendingInvitation: boolean;
};
```

`pendingInvitation` es `true` solo si `role === 'professor'` y no tiene ningún `ProfessorTenant` con `isActive: true`. Se calcula en cada respuesta.

## Endpoints

### POST /api/auth/firebase/verify

**Auth:** pública; el `idToken` del cuerpo es la credencial. Todos los roles.

```ts
z.object({
  idToken: z.string().min(1),
  role: z.enum(['student', 'professor']).optional(),
})
```

| Caso | Resultado |
|---|---|
| Existe por `firebaseUid` o por correo (incluye invitados y admins) | 200; `role` se ignora |
| No existe y llega `role` | crea `AuthUser` y perfil; 200 |
| No existe y no llega `role` | 409 `ROLE_REQUIRED`; no crea nada |

**200**
```json
{ "accessToken": "...", "refreshToken": "...", "user": { "id": "...", "email": "...", "name": "...", "role": "professor", "pendingInvitation": true } }
```

**409 (pedir rol)**
```json
{ "error": "Elige si eres estudiante o profesor. Si no ves la opción, actualiza la app.", "code": "ROLE_REQUIRED" }
```

**Errores:** 400 cuerpo inválido, incluido `role` administrador (`{ "error": "...", "errors": [] }`); 401 token inválido o vencido; 503 Firebase deshabilitado.

**Notas**
- El perfil de profesor se crea con `phone: '-'`, como en la invitación. `ProfessorModel.phone` es obligatorio y `''` no pasa la validación (el código actual usa `''`).
- Si falla la creación del perfil, se borra el `AuthUser` (igual que en `/register`).

### GET /api/auth/firebase/me

**Auth:** Bearer Firebase. Todos los roles, solo el propio usuario.
**200:** `SessionUser` plano (como hoy, más `pendingInvitation`).
**Errores:** 401; 404 usuario sin registrar (no crea usuarios); 503.

### POST /api/auth/firebase/register

Sin cambios respecto a la tarea 0. `user` incluye además `pendingInvitation` (en 200 y 201).

### POST /api/admin/tenants

**Auth:** JWT (middleware actual de `/api/admin`), solo `super_admin`.

```ts
z.object({
  name: z.string().trim().min(2),
  slug: z.string().trim().min(1).optional(),
  domain: z.string().trim().min(1).optional(),
  adminEmail: z.string().trim().toLowerCase().email(),
  adminName: z.string().trim().min(2),
  config: z.record(z.string(), z.unknown()).optional(),
})
```

**201:** respuesta actual más `"welcomeEmail": "sent" | "failed"`.
**Errores:** 400; 401; 403; 409 correo o slug ya usado.

**Notas**
1. Tras crear el club: `admin.auth().getUserByEmail`; si no existe, `createUser({ email, displayName })` sin contraseña. Guardar el `uid` en `AuthUser.firebaseUid`.
2. Enviar el correo (ver "Envío").
3. Si fallan 1 o 2, el club queda creado y se responde `welcomeEmail: "failed"`; se recupera con el reenvío.

### POST /api/admin/tenants/:id/admin-invite

Reenvía el correo de bienvenida al admin del club.

**Auth:** JWT, solo `super_admin`. **Cuerpo:** ninguno (el correo sale del club, nunca del cliente).

```ts
z.object({ id: z.string().regex(/^[a-f0-9]{24}$/i) })
```

**200:** `{ "message": "Correo enviado", "email": "admin@club.com" }`
**Errores:** 400 id inválido; 401; 403; 404 club o admin no encontrado; 409 club inactivo; 429 más de 1 envío por club cada 60 s o límite de Firebase; 502 Firebase no pudo enviar; 503 Firebase deshabilitado.

**Notas:** si el admin aún no tiene usuario Firebase (clubes anteriores), se crea antes de enviar. Se puede reenviar aunque ya tenga contraseña.

## Business Rules

### Envío del correo
- `generatePasswordResetLink` **no se usa**: no envía. El backend llama a `POST https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$FIREBASE_WEB_API_KEY` con `{ "requestType": "PASSWORD_RESET", "email": "...", "continueUrl": "$APP_WEB_URL" }` y la cabecera `X-Firebase-Locale: es`. Firebase envía el correo.
- Variables nuevas: `FIREBASE_WEB_API_KEY`, `APP_WEB_URL` (su dominio debe estar autorizado en Firebase).
- Plantilla: es la de "restablecer contraseña" de la consola, compartida con las recuperaciones. Su texto debe servir para ambos casos.
- Enlace de un solo uso; la caducidad la fija Firebase (aprox. 1 hora).
- No registrar en logs el enlace ni la API key.

### Contraseña única (criterio 5)
- Regla: mínimo 8 caracteres y al menos un número.
- En el camino Firebase el backend no ve la contraseña. La regla obligatoria es la **Password policy** de Firebase Auth (consola: longitud mínima 8, requiere número, modo obligatorio, sin forzar cambio al iniciar sesión). Cubre registro y enlace de bienvenida; comprobarlo con una prueba manual.
- La app repite la regla en el formulario de registro.

```ts
export const PasswordSchema = z
  .string()
  .min(8, 'La contraseña debe tener al menos 8 caracteres')
  .regex(/\d/, 'La contraseña debe incluir un número');
```

- `PasswordSchema` se usa en `RegisterSchema` (`POST /api/auth/register`, camino marcado como obsoleto).
- `LoginSchema` y el formulario de inicio de sesión no cambian: las cuentas con 6 o 7 caracteres siguen entrando.

### Roles
- El cliente nunca fija `tenant_admin` ni `super_admin`, ni cambia el rol de un usuario existente.
- Profesor sin invitación: se crea como `professor` sin club. Al invitarlo, `POST /api/tenant/professors/invite` lo vincula y `pendingInvitation` pasa a `false`.
- Todos los correos se comparan en minúsculas.

## Flutter Integration Notes

- `ROLE_REQUIRED` (409): no es un error visible. Mantener la sesión Firebase, ir a `/choose-role` (Estudiante / Profesor) y repetir `/verify` con `role`. "Cancelar" cierra sesión.
- Aplica a Google y a correo/contraseña (cuenta Firebase cuyo `/register` falló). Desde la pantalla de registro con rol ya elegido, enviar `role` directamente.
- El estado de autenticación que usa `/me` debe tratar el 404 como "sin perfil", no como sesión iniciada.
- `UserModel` añade `pendingInvitation` (por defecto `false`).
- `pendingInvitation == true`: redirigir siempre a `/pending-invitation`, antes de cualquier otra regla del router (incluidas las salidas tempranas de `/book-court`, `/manage-schedules` y `/select-tenant`). Texto "Pendiente de invitación", botón "Comprobar de nuevo" (`/me`) y "Cerrar sesión".
- Registro: validar 8 caracteres y un número; actualizar los mensajes de "6 caracteres" del registro.
