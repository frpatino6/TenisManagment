# CourtHub — Revisión UI/UX del home del profesor

Fecha: 2026-12-29 · `main` en `62878ad0` · Android e iOS

## Resumen

El home aguanta texto grande y tiene un buen selector de días, pero hay **un error que puede registrar cobros equivocados** al completar una clase. Además, deslizar para actualizar no refresca las clases, y el selector de centro empuja la agenda hacia abajo. Revisión hecha leyendo el código; no se probó en el emulador porque estaba en uso. `flutter test test/features/professor`: 143/143.

Rutas relativas a `mobile/lib/features/professor/presentation/`.

## 🔴 Critical

| Antes | Después | Por qué |
| --- | --- | --- |
| Monto con `double.tryParse` sobre un campo libre (`widgets/schedule_widget.dart`, `_showCompleteDialog`) | Solo dígitos (`FilteringTextInputFormatter.digitsOnly`) y no dejar completar con un monto inválido | "50.000" se guarda como $50 cobrados; "50,000" no registra pago y aun así dice "pago registrado". El servidor solo exige que sea mayor que 0 |

## 🟠 High

| Antes | Después | Por qué |
| --- | --- | --- |
| Deslizar para actualizar llama a `refreshAll()`, que no invalida `scheduleByDateProvider` (`providers/professor_provider.dart:245`) | Añadirlo a `refreshAll()` y esperar la recarga en `onRefresh` | La lista de clases no cambia y el indicador desaparece antes de que lleguen los datos |
| "Completar" y "Cancelar" salen en cualquier fecha (`widgets/schedule_widget.dart`, `_buildClassItem`) | "Completar" solo cuando la clase ya empezó | Se puede completar y cobrar una clase de la semana que viene; el servidor tampoco lo impide |
| Al cambiar de centro se ignora si el guardado falló (`widgets/tenant_selector_widget.dart:468`, `setTenantWithoutLoading`) | Usar `switchTenant` y avisar si devuelve `false` | Dice "Centro cambiado" aunque el servidor no lo guardó |
| Tarjeta de centro grande encima de la agenda (`widgets/tenant_selector_widget.dart`) | Una línea en la cabecera, como el home del alumno (`ActiveCenterButton`) | Repite el nombre, muestra el `slug` y un aviso fijo; las clases, que es lo que se viene a ver, quedan abajo |

## 🟡 Medium

| Antes | Después | Por qué |
| --- | --- | --- |
| Una clase completada desaparece de la lista (`backend/src/application/controllers/ProfessorDashboardController.ts`, `getScheduleByDate` filtra `confirmed` y `pending`) | Incluir `completed`, sin botones | El profesor no puede repasar lo que dio en el día; el estado "Completada" de la app nunca se ve |
| Errores de clases y ganancias sin botón de reintentar (`widgets/schedule_widget.dart`, `widgets/earnings_widget.dart`) | "Reintentar" que invalide el proveedor | Hay que adivinar que se puede deslizar |
| "¿Pago recibido?" viene activado | Que el profesor elija "Pagado" o "Pendiente" | Un toque rápido da por cobrado algo que no se cobró |
| "Cancelar" junto a "Completar" | "Cancelar reserva" | Se confunde con cerrar |

## 🟢 Low

| Antes | Después | Por qué |
| --- | --- | --- |
| "Analytics" en las acciones rápidas (`screens/professor_home_screen.dart`) | "Estadísticas" | El resto está en español |
| Estado de la clase en letra de 10 | 12 como mínimo | Cuesta leerlo |
| `CircularProgressIndicator` | `CircularProgressIndicator.adaptive` | Aspecto nativo en iOS |
| "Hoy" se fija al abrir (`_today()` en `initState`) | Recalcular al volver a la app | Si queda abierta de un día para otro, sigue en ayer |

## Lo que está bien

- Selector de días claro, con etiquetas para lector de pantalla.
- Ganancias separa lo cobrado de lo que falta por cobrar.
- El texto grande reorganiza las tarjetas en columna.
- Un centro suspendido oculta las acciones que no se pueden hacer.

## Siguientes pasos

1. Corregir el monto al completar una clase (y validar en el servidor).
2. Refrescar las clases al deslizar.
3. "Completar" solo en clases que ya empezaron.
4. Selector de centro compacto y con aviso si falla el guardado.

## A comprobar en el emulador

- Cuánto queda visible de la agenda al abrir la pantalla.
- Fluidez del desenfoque al hacer scroll.
