---
paths:
  - "backend/src/**/*.test.ts"
  - "**/*_test.dart"
  - "mobile/test/**/*.dart"
---

# Tennis Management — Convenciones de tests unitarios

Aplica al escribir o modificar `*.test.ts` (Jest, backend Express) y `*_test.dart` (Flutter).

## Backend / Jest

### Ubicación y ejecución
- Tests en `backend/src/__tests__/` (`unit/`, `application/`, `domain/`, `e2e/`, `integration/`); nombre `NombreClase.test.ts`. `integration/` está excluido de `npm test`.
- Helpers reutilizables en `src/__tests__/utils/test-helpers.ts` (`MockHelper`, `TestDataFactory`) y `src/__tests__/mocks/`. Úsalos antes de crear nuevos.
- Ejecutar solo lo afectado mientras iteras: `cd backend && npx jest src/__tests__/unit/Foo.test.ts`; suite completa una vez al final (`npm test`).

### Patrón de setup
- Importar de `@jest/globals`: `describe, it, beforeEach, expect, jest`.
- Cabecera de archivo con comentario breve (ticket y propósito); sin comentarios inline.
- Controladores/casos de uso: `jest.mock('<ruta del modelo o servicio>')` para modelos Mongoose y servicios externos (PasswordService, JwtService, Firebase); mocks de `req`/`res`/`next` como objetos con `jest.fn()`. No tocar BD ni servicios reales.
- Servicios que necesitan persistencia real: `MongoMemoryServer` + `mongoose.connect` en `beforeAll`, limpieza con `deleteMany({})` en `beforeEach`, `mongoose.disconnect()` y `mongo.stop()` en `afterAll`.
- `beforeEach`: crear/reconfigurar mocks con valores de retorno controlados; `jest.clearAllMocks()` cuando se reutilizan mocks de módulo.

### Nombres
- `describe('NombreClase')` > `describe('metodo')` > `it('describe el comportamiento esperado')`.

### Qué cubrir por método
1. Camino feliz: salida y efectos secundarios correctos.
2. Cada error/rama de fallo (no encontrado, no autorizado, validación, conflicto).
3. Aislamiento por tenant (`tenantId` presente en consultas y no tomado del body del usuario) en lógica multi-tenant.
4. Ramas por rol (admin, profesor, estudiante) por separado.
5. Entradas inválidas rechazadas por Zod / middleware de auth.

### Aserciones
- `toEqual` para objetos, `toBe` para primitivos, `expect.objectContaining` para subconjuntos.
- `rejects.toThrow(...)` o `rejects.toBeInstanceOf(...)` para errores async.
- Verificar argumentos con `toHaveBeenCalledWith(...)`, y `toHaveBeenCalledTimes(n)` cuando importe.
- Respuestas HTTP: verificar `status` y el cuerpo `{ success, data, message }`.

## Flutter / Dart

- Paquete `flutter_test`: `test` para lógica pura/modelos, `testWidgets` para widgets. `import 'package:flutter_test/flutter_test.dart'` y `package:tennis_management/...`.
- Ubicación: `mobile/test/features/<feature>/...` espejando `lib/features/<feature>/...`; archivo `<nombre>_test.dart`.
- `group('NombreClase', () { ... })` y `test('should ...', ...)`; aserciones con `expect(x, equals(y))`.
- Modelos: probar `fromJson`/`toJson`, valores opcionales y casos inválidos.
- Providers Riverpod: `ProviderContainer` con `overrides`; nunca mockear providers globalmente. Para notifiers async cubrir estado inicial, `AsyncData`, `AsyncError` y `AsyncLoading`.
- Usar `const` en fixtures; ejecutar `flutter test <archivo>` mientras iteras y la suite completa al final.
