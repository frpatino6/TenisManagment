# Tennis Management — Contexto del proyecto para agentes de código

## Qué es

Sistema de gestión de clases de tenis (multi-tenant) que conecta profesores y estudiantes: reservas, horarios, pagos, servicios (clase individual, grupal, alquiler de cancha) y administración por tenant.

- **Producción**: Web https://tennis-management-fcd54.web.app · API https://tenismanagment.onrender.com · Health `/health`
- **Idioma**: documentación y respuestas en español; nombres técnicos en inglés.

---

## Stack

| Capa | Tecnología | Notas |
|---|---|---|
| Backend | Node.js + Express + TypeScript | `backend/`, arquitectura hexagonal, Mongoose, Zod, Inversify, firebase-admin, JWT |
| Base de datos | MongoDB (Mongoose) | |
| Tests backend | Jest + ts-jest + supertest | `mongodb-memory-server` en algunos tests |
| Mobile / Web | Flutter (Dart SDK ^3.9) | `mobile/`, flutter_riverpod 3 + riverpod_annotation/generator, go_router, Firebase |
| Landing | Angular 21 | `landing/` |
| Hosting | Render (API) · Firebase Hosting (web Flutter y landing) | |

---

## Estructura

```
backend/src/
  application/      casos de uso, controladores, servicios
  domain/           entidades y repositorios (interfaces)
  infrastructure/   base de datos (modelos Mongoose), servicios externos
  presentation/     rutas y servidor Express
  __tests__/        unit/ application/ domain/ e2e/ integration/ utils/ mocks/ fixtures/
mobile/lib/         core/ (config, widgets base) · features/ · main.dart
mobile/test/        espejo de lib/features
landing/            Angular
docs/               toda la documentación (ver abajo)
scripts/ config/    utilidades y configuración
```

### Documentación (`docs/`, índice en `docs/README.md`)

`architecture/` · `analysis/` · `deployment/` (incluye `deployment/ci-cd/`) · `testing/` · `guides/` · `sprints/`

---

## Flujo de trabajo (obligatorio)

- Nunca trabajar en `main`. Para cada tarea: `git checkout main && git pull origin main && git checkout -b feature/descripcion-corta` (o `fix/...`, `chore/...`).
- Commits convencionales (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`).
- No hacer commit, push ni merge sin que el usuario lo pida.

---

## Convenciones de código

### Backend
- Arquitectura hexagonal/Clean: entidades de dominio puras, casos de uso con la lógica de aplicación, controladores solo HTTP, repositorios abstraen el acceso a datos, inyección de dependencias (Inversify). Aplica al crear y al editar.
- Principios SOLID en todo archivo `.ts` nuevo o modificado.
- TypeScript estricto: sin `any`, interfaces/tipos explícitos, clases de error propias, `async/await`.
- Validación de entrada con Zod; Firebase Auth/JWT con middleware de protección de rutas; secretos solo por variables de entorno.
- Mongoose: esquemas con validación e índices; reutilizar métodos de repositorio existentes antes de crear nuevos.
- REST con códigos HTTP correctos. Formato de respuesta:
  - Éxito: `{ success: true, data: T, message?: string }`
  - Error: `{ success: false, message: string, errors?: any[] }`
- Antes de dar algo por terminado: `npx tsc --noEmit`, `npm run lint`, `npm test` en `backend/`. Sin errores de tipos ni imports sin usar.
- **Tests unitarios obligatorios** al crear o modificar backend: revisar y actualizar los tests relacionados. Convenciones en [`.claude/rules/test-conventions.md`](.claude/rules/test-conventions.md).
- Sin endpoints, rutas ni controladores de debug; usar logging y configuración por entorno.

### Mobile (Flutter)
- Feature-first + Riverpod; lógica de negocio fuera de los widgets.
- Usar APIs modernas: `color.withValues(alpha: x)` en vez de `withOpacity`; corregir todo warning de deprecación.
- Antes de terminar: `flutter analyze` y `dart format` sin issues (en `mobile/`).
- Tests de widgets/lógica en `mobile/test/` espejando `lib/`.

### Comentarios (backend y mobile)
- Sin comentarios inline entre líneas de código, ni dentro de widgets/métodos de UI.
- Solo comentario de cabecera a nivel de clase (o método de lógica de negocio) cuando hay lógica compleja. Preferir nombres claros.

---

## Versionado y deploy

- Versión semántica (MAJOR.MINOR.PATCH). Nunca hardcodear versiones en código (Dart: `package_info_plus`). Mantener `mobile/pubspec.yaml` y `backend/package.json` coherentes.
- **Render (backend)**: si hay cambios en backend, subir `version` en `backend/package.json` en un commit aparte antes del deploy; verificar con `npm run build`; el push a la rama de deploy dispara Render; verificar `/health` después. Nunca desplegar backend con cambios sin subir versión.
- **Firebase (web Flutter)**: `flutter clean`, verificar versión en `pubspec.yaml`, `flutter build web --release`, `firebase deploy --only hosting`; comprobar que el build servido contiene la versión nueva. No desplegar si hay errores de build o versiones desfasadas.
- Landing y CI/CD: ver `docs/deployment/DEPLOY_LANDING.md` y `docs/deployment/ci-cd/`.

---

## Reglas de estilo y respuesta

- **Ediciones mínimas:** modificar solo las líneas necesarias; no reescribir archivos ni bloques grandes.
- **Sin explicaciones** de qué cambiaste, por qué o cómo funciona, salvo que se pida.
- **Respuestas concisas:** si una acción tiene éxito, confirmar en una línea.
- **Sin diffs ni código completo** en la respuesta: nombre del archivo y descripción corta en texto plano.
- **Sin resúmenes por cada fix** en ejecuciones de varios cambios: una nota breve al final.
- No recapitular lo que el usuario ya ve (diff, PR, salida de herramientas); decir solo lo no visible: lo no verificado, riesgos, decisiones pendientes.
- **CodeGraph first:** si existe `.codegraph/` en la raíz, usar `codegraph_explore` antes de grep/find/lectura de archivos para explorar código. Si no existe, no indexar (decisión del usuario) y usar las herramientas normales.

---

## Flujo multi-agente de review

Claude Code y sus subagentes (`.claude/agents/`) implementan y revisan.

1. El agente implementador abre el PR (nunca hace merge).
2. Un agente `code-reviewer` revisa solo el diff del PR (bloqueantes y regresiones) y devuelve hallazgos.
3. Un agente `architect` decide para cada hallazgo: corregir en este PR, rechazar (con motivo) o mover a una spec.
4. Los fixes los hacen agentes implementadores en el mismo PR; se repite hasta que no haya bloqueantes.
5. Solo entonces el usuario hace merge.
