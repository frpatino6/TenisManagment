# Tareas 002

> Los agentes no deben empezar esta spec si `requirements.md` no está en `Status: Approved`. Rama propia desde `main` actualizado: `feature/002-acceso-y-registro` (o `fix/002-acceso-y-registro`); nunca trabajar en `main`. Sin commit, push ni merge sin que el dueño lo pida; el agente abre el PR y el dueño hace el merge.

Status: Draft | Rama: feature/acceso-y-registro

0. backend-implementer (CRÍTICO, primero, PR aparte): exigir token y lista blanca student/professor en `/api/auth/firebase/register`. Files: `routes/firebaseAuth.ts`, `FirebaseAuthController.ts`, schema Zod, tests. Hecho cuando: tests cubren sin token 401, `super_admin`/`tenant_admin` 400, uid distinto rechazado, registro válido OK. Verificar que la app sigue registrando (envía token) antes de desplegar; versión de backend sube.
1. api-contract-writer: contrato de login con rol opcional, reenvío de bienvenida y regla de contraseña. Hecho cuando: schemas Zod definidos.
2. backend-implementer: rol en primer ingreso con Google (solo student/professor). Files: `FirebaseAuthController.ts`, tests.
3. backend-implementer: correo de bienvenida al admin del club + reenvío. Files: caso de uso de alta de club, `TenantAdminController.ts`, tests.
4. backend-implementer: unificar regla de contraseña y declarar camino de registro único. Files: `AuthController.ts`, validadores, tests.
5. flutter-implementer: pantalla de elección de rol y pantalla "Pendiente de invitación". Files: `features/auth/`, `app_router.dart`.
6. flutter-test-generator: tests de ambos flujos en `mobile/test/features/auth/`.
6b. flutter-implementer: botón "Ingresar" visible en la landing con URL en `environment`. Files: `landing/src/app/core/layout/header/header.html`, `.ts`, `environments/`, spec del componente. Hecho cuando: test del header pasa y build de landing OK.
7. security-auditor (incluye `/firebase/register` y que no se pueda crear super admin): revisar escalada de rol y enlaces de contraseña.
8. code-reviewer: revisar el PR completo.
