# CourtHub — Revisión UI/UX: home del administrador

## Resumen

La pantalla está ordenada, se adapta a letra grande y sigue el estilo de vidrio. Lo más urgente son los datos del "Resumen de hoy" y dos acciones que pueden dejar al administrador sin salida o sin código. Revisión hecha leyendo el código (14 tests de la pantalla pasan, analyze sin avisos); **no se probó en el emulador**.

Las rutas son relativas a `mobile/lib/features/tenant_admin/presentation/`.

## 🟠 Alto

| Antes | Después | Por qué |
| --- | --- | --- |
| "Cambiar" genera un código nuevo al primer toque (`widgets/join_code_dialog.dart:71`) | Pedir confirmación: "El código actual dejará de funcionar" | No se puede deshacer; los alumnos que ya lo tienen no pueden entrar |
| Si fallan las métricas, toda la pantalla es un error con "Reintentar" (`screens/tenant_admin_home_screen.dart:62-83`) | Mostrar encabezado y accesos siempre; el error solo en "Totales del club" | El admin pierde Reservas, Deudas y hasta "Cerrar Sesión" |
| "Reservas de hoy" cuenta también las canceladas (`backend/src/application/use-cases/GetDaySummaryUseCase.ts:37`) | Excluir canceladas del total | El total no cuadra con "Confirmadas" + "Por confirmar" y contradice el resto de la app |

## 🟡 Medio

| Antes | Después | Por qué |
| --- | --- | --- |
| "Resumen de hoy" solo se actualiza al deslizar o reintentar (`providers/tenant_admin_provider.dart:38`) | Invalidarlo al confirmar pagos y al crear o cancelar reservas, o al volver a la home | Se ven cifras viejas justo después de cobrar |
| "Saldo a favor" (acumulado histórico) está dentro de "Resumen de hoy" (`widgets/day_summary_card.dart:109`) | Moverlo a "Totales del club" | Parece dinero de hoy |
| `onRefresh` no espera las respuestas ni recarga "Partidos por validar" (`screens/tenant_admin_home_screen.dart:103-107`) | `await Future.wait([...ref.refresh(x.future)])` e incluir `clubPendingMatchesProvider` | La rueda se cierra antes de tener datos |
| "Partidos por validar" va antes del resumen y puede tener muchas tarjetas (`screens/tenant_admin_home_screen.dart:121`) | Mostrar un aviso con la cantidad, o 2 tarjetas y "Ver todos" | Empuja el resumen y los accesos fuera de la pantalla |
| Posible: `tenantInfoProvider` no depende del centro activo (`providers/tenant_admin_provider.dart`) | `ref.watch(currentTenantIdProvider)` | Tras cerrar sesión y entrar con otro club podría verse el nombre anterior. Por comprobar |

## 🟢 Bajo

| Antes | Después | Por qué |
| --- | --- | --- |
| "Copiar" no avisa nada (`widgets/join_code_dialog.dart:78`) | SnackBar "Código copiado" | No se sabe si funcionó |
| `CircularProgressIndicator` (`widgets/day_summary_card.dart:41`) | `CircularProgressIndicator.adaptive` | Aspecto nativo en iPhone |

## Lo que está bien

- Accesos agrupados por tarea: Día a día, Gestión y Club.
- La cuadrícula de accesos baja columnas para no partir palabras.
- El interruptor de directorio vuelve atrás y avisa si falla.

## Siguientes pasos

1. Confirmación en "Cambiar código".
2. Que un fallo de métricas no tape la pantalla.
3. Corregir el total de reservas de hoy y el refresco del resumen.
