# Diseño 002

Status: Approved

## Capas
- Backend: `FirebaseAuthController.ts` (recibir rol permitido en el primer ingreso; solo `student` o `professor`), caso de uso de alta de club (correo de bienvenida con enlace de contraseña vía Firebase Auth, p. ej. enlace de restablecimiento), validador Zod compartido de contraseña. Decidir un único camino de registro y marcar el otro como obsoleto.
- `routes/firebaseAuth.ts:12` + `FirebaseAuthController.ts:197,244-249`: poner `firebaseAuthMiddleware` en `/firebase/register`, validar el cuerpo con Zod (`role: z.enum(['student','professor'])`) y leer uid/correo del token. Prioridad crítica y urgente: tarea 0 aprobable sola, en PR aparte (`fix/002-firebase-register`), antes que el resto de la spec. Pre-despliegue: confirmar que la app envía token al registrar y revisar usuarios `super_admin`/`tenant_admin` existentes que nadie creó.
- Landing: `landing/src/app/core/layout/header/header.html:25,65` -> botón "Ingresar" prominente; URL desde `environment` de Angular.
- Mobile: pantalla de elección de rol tras primer ingreso con Google; pantalla "Pendiente de invitación"; `app_router.dart` para ambos casos.

## Datos y API
- Sin cambios de modelo salvo, si hace falta, marca de "rol confirmado" en `AuthUserModel`.
- Contrato: el endpoint de login con Firebase acepta `role` opcional solo para usuario nuevo; ignorado si el usuario ya existe. Delegar a `api-contract-writer`.

## Seguridad
- El rol nunca se acepta del cliente para admin/super admin ni para usuarios existentes (evita escalada).
- Enlaces de contraseña con caducidad y de un solo uso.
- Reenvío con límite de frecuencia.

## Pruebas
Unit/supertest: `/firebase/register` sin token (401), con `role: super_admin`/`tenant_admin` (400), uid del cuerpo distinto al del token (rechazo), registro válido student/professor; elección de rol válida/ inválida (admin rechazado). Landing: test del componente header (texto "Ingresar", URL desde environment), usuario existente no cambia rol, envío de correo (mock). Flutter: flujo de elección de rol y pantalla pendiente.
