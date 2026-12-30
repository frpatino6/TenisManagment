# CourtHub — Revisión UI/UX del home del alumno

Fecha: 2026-12-29 · Rama `feature/home-admin-ux` (incluye cambios sin commit)

## Resumen

Base sólida: aguanta texto al 200 %, tiene estados de carga y error en la próxima clase y el diseño de vidrio es coherente. Lo más importante es el **contexto de centro**: el home no dice en qué centro está el alumno y la tarjeta del centro favorito puede reservar en otro. Revisión hecha leyendo el código; no se probó en dispositivo. `flutter test test/features/home`: 19/19.

Rutas relativas a `mobile/lib/`.

## 🔴 Critical

Ninguno.

## 🟠 High

| Antes | Después | Por qué |
| --- | --- | --- |
| "Reservar cancha" del centro favorito abre `/book-court` sin pasar el centro (`features/home/presentation/widgets/favorite_tenant_card.dart:100`) | Cambiar al centro de la tarjeta antes de abrir la reserva | La reserva se abre en el centro activo, que puede no ser el que muestra la tarjeta |
| El home no muestra el centro activo (`features/home/presentation/screens/home_screen.dart:118`) | Nombre del centro en la cabecera, con toque para cambiarlo | Con varios centros, el alumno no sabe dónde va a reservar |
| Mientras cargan las preferencias, o si fallan, se ve "¡Bienvenido! Agrega favoritos" (`home_screen.dart:299`; `favoriteProfessorsProvider` devuelve `[]`) | Distinguir carga (esqueleto), error (reintentar) y vacío | Parece que se perdieron los favoritos y el contenido salta al llegar |
| Una reserva de cancha como próxima clase muestra "Profesor no disponible" (`features/home/presentation/widgets/next_class_card.dart:103`) | Si `serviceType == 'court_rental'`, mostrar "Cancha" y su nombre; título "Próxima reserva" | Parece un error en la reserva |

## 🟡 Medium

| Antes | Después | Por qué |
| --- | --- | --- |
| Cuatro botones de reserva: "Reservar clase", "Reservar", "Reservar cancha", "Reservar Cancha" | Un botón principal en la tarjeta superior; los de favoritos con menos peso | Todos destacan igual y ninguno guía |
| Toda la tarjeta superior abre "Mis Reservas", sin señal visual (`next_class_card.dart:22`) | Icono `chevron_right` junto a la reserva; sin toque cuando no hay clases | No se descubre, y alrededor de "Reservar clase" un toque fallido lleva a otra pantalla |
| Posible: tras reservar una cancha, la próxima clase sigue desactualizada (`features/booking/presentation/screens/book_court_screen.dart`; solo `book_class_screen.dart:944` la refresca) | `ref.invalidate(studentBookingsProvider)` al confirmar. Verificar antes en dispositivo | El home queda montado debajo y no vuelve a pedir datos |
| No hay gesto para actualizar (`home_screen.dart:109`) | `RefreshIndicator.adaptive` que invalide reservas y preferencias | Los cambios hechos por el club o el profesor no se pueden traer a mano |
| La tarjeta del centro muestra el `slug` (`favorite_tenant_card.dart:84`) | Quitarlo o mostrar la dirección | Es un identificador interno |
| "Error al cerrar sesión: $e" (`home_screen.dart:288`) | Mensaje fijo y el detalle al log | El alumno ve texto técnico |

## 🟢 Low

| Antes | Después | Por qué |
| --- | --- | --- |
| Nombre del profesor sin codificar en la URL (`favorite_professor_card.dart:23` y `:113`) | `Uri(path: ..., queryParameters: {'name': professor.name})` | Un `&` o `#` corta el nombre |
| `user.name.split(' ').first` (`features/home/presentation/widgets/user_profile_card.dart:26`) | `user.name.trim().split(' ').first` | Un espacio inicial deja "Hola, " |
| El avatar no responde al toque (`user_profile_card.dart:35`) | Que abra el mismo menú de cuenta | Es donde la gente suele tocar |
| `CircularProgressIndicator` (`home_screen.dart:46`) | `CircularProgressIndicator.adaptive` | Aspecto nativo en iOS |
| "Centro Favorito", "Reservar Cancha", "Reservar cancha" | Mayúscula solo en la primera palabra | Consistencia |

## Oportunidades

- La tarjeta superior cambia de tamaño al pasar de carga a datos: `AnimatedSize` 200 ms con `Cubic(0.23, 1, 0.32, 1)`, sin animación si `MediaQuery.disableAnimationsOf(context)`.

## A comprobar en dispositivo

- Fluidez del desenfoque (`blurSigma = 28`) al hacer scroll en un Android de gama media, en modo profile.
- Legibilidad del vidrio en tema claro y oscuro.

## Lo que está bien

- Sin desbordes a 1.0, 1.3 y 2.0 de escala de texto, con y sin favoritos.
- La rejilla de acciones elige columnas según la palabra más larga.
- El botón de reservar sigue disponible aunque la próxima clase cargue o falle.
- Encabezados y tooltips accesibles, y un solo nivel de vidrio por grupo.

## Siguientes pasos

1. Centro activo visible y reserva desde favorito en el centro correcto.
2. Estados de carga y error en favoritos.
3. Próxima reserva correcta para canchas y refrescada (con pull-to-refresh).
4. Jerarquía de los botones de reserva.

## Fuera del alcance UI/UX

- `features/booking/presentation/screens/book_court_screen.dart:75`: registra la configuración de pagos del centro en el log.
- `features/home/presentation/widgets/recent_activity_list.dart:56`: `cacheExtent` obsoleto.
