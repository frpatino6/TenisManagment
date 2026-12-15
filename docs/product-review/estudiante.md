# Revisión de producto: rol Estudiante

Revisado en el código (pantallas en `mobile/lib/features/` y rutas en `backend/src/presentation/routes`). Lo que no pude comprobar va marcado como `por verificar`. No se tocó código ni datos.

## 1) Qué puede hacer hoy el estudiante

- Entrar y registrarse (`/login`, `/register`). Si no tiene centro favorito, lo mandan a elegir uno (`/select-tenant`).
- Inicio con 7 accesos: Reservar Clase, Reservar Cancha, Mis Reservas, Actividad Reciente, Ranking, Torneos, Mi Balance (`home/quick_actions_grid.dart`).
- Menú del inicio: Perfil, Cambiar Centro, Tema, Cerrar sesión (`home_screen.dart`).
- Reservar clase: ver horarios de profesores, elegir uno y confirmar (`/book-class`, `/professor/:id/schedules`, `/confirm-booking`).
- Reservar cancha: elegir cancha y hora libre (`/book-court`).
- Ver sus reservas (`/my-bookings`), su actividad (`/recent-activity`), su historial de pagos (`/student/payments/history`).
- Ver su saldo y recargarlo con pago en línea (Wompi) si el centro lo tiene activo (`/my-balance`).
- Pedir un servicio (`/request-service`).
- Ver ranking, reportar el resultado de un partido contra otro jugador (`/ranking`, `report_match_screen.dart`).
- Ver torneos, inscribirse a una categoría, ver cuadros y grupos (`/tournaments`, `tournament_detail_screen.dart`).
- Marcar profesores y centros favoritos (`/student/preferences`, en el servidor).
- Cambiar el tema visual (`/theme-settings`).

## 2) Qué funciona bien

- Las canchas ya distinguen tenis, pádel o mixta (`court_model.dart`), así que la base sirve para ambos deportes.
- La reserva espera la confirmación del pago y avisa cuando se confirma sola (`confirm_booking_screen.dart`).
- El saldo se calcula bien: las reservas canceladas no cuentan (`BalanceService.ts`).
- Si el centro no tiene pago en línea, el botón de recargar no aparece, en vez de fallar (`my_balance_screen.dart`).
- Las rutas del estudiante en el servidor exigen sesión y rol estudiante (`student.ts`) o sesión y centro (`studentDashboard.ts`).
- Ranking, torneos con inscripción por categoría y ver "Inscrito" (`tournament_detail_screen.dart`).

## 3) Problemas encontrados

1. **El estudiante no puede cancelar una reserva.** El botón "Cancelar" existe y pide confirmación, pero al aceptar sólo muestra "Funcionalidad de cancelación en desarrollo". En el servidor no hay ninguna ruta de cancelación para el estudiante (sólo la tienen profesor y administrador). Importa porque la persona queda atrapada y llamará al club para todo. Arreglo: crear la cancelación con regla clara de tiempo (por ejemplo hasta 12 h antes) y devolver el saldo. Prioridad Alta, esfuerzo M. (`my_bookings_screen.dart`, `student.ts`)
2. **Reportar un partido no se valida.** Cualquier jugador con sesión puede registrar "ganó X, perdió Y" para cualquier pareja, y el ranking cambia al instante, sin que el otro jugador confirme. Importa porque permite hacer trampa y genera peleas. Arreglo: que el rival confirme (o el profesor/club valide) antes de mover el ranking, y que quien reporta sea uno de los dos jugadores. Prioridad Alta, esfuerzo M. (`MatchController.ts`, `report_match_screen.dart`)
3. **Torneos: el servidor no revisa el rol.** La app esconde los botones de crear/editar a los estudiantes, pero en el servidor no encontré ninguna revisión de rol en las rutas de torneos (crear, editar, generar cuadros). Un estudiante con conocimientos podría crear o alterar torneos. `por verificar` en los casos de uso. Arreglo: permitir sólo administrador del centro. Prioridad Alta, esfuerzo S. (`tournament.ts`, `TournamentController.ts`)
4. **El perfil no se puede abrir.** En el menú, "Perfil" tiene una nota pendiente y no hace nada; la pantalla de editar perfil existe (`/edit-profile`) pero el estudiante no llega a ella. Prioridad Media, esfuerzo S. (`home_screen.dart`)
5. **Reserva de clase y de cancha sin dinero claro.** Si el saldo no alcanza, la reserva queda esperando y el botón dice "Recargar y Reservar"; no hay otra forma de pagar (efectivo, transferencia) desde la app, ni se explica cuánto falta. Si el centro no tiene pago en línea, la reserva se confirma sin cobrar y queda como deuda. Importa porque el estudiante no sabe qué va a pasar con su plata. Arreglo: mostrar antes de confirmar "Precio / Tu saldo / Te faltan" y el método disponible. Prioridad Media, esfuerzo M. (`confirm_booking_screen.dart`, `book_court_screen.dart`)
6. **Dos listas de reservas y dos de horarios en el servidor** (`student.ts` y `studentDashboard.ts` repiten reservas, reservar clase, saldo). Se puede dar resultados distintos según la pantalla. Prioridad Baja, esfuerzo M. (`student.ts`, `studentDashboard.ts`)
7. **Actividad y pantallas muy largas y con textos de depuración.** `book_court_screen.dart` (1.700 líneas) y otras tienen mensajes internos; un cambio pequeño es riesgoso. Prioridad Baja, esfuerzo L.
8. **Palabras de tenis fijas.** Los textos dicen "Reservar Clase", icono de raqueta, "tenis" en la tarjeta de canchas. Para pádel conviene que el centro elija su deporte y que los textos y el icono se adapten. Prioridad Media, esfuerzo S. (`quick_actions_grid.dart`, `book_court_screen.dart`)
9. **Rutas sin control por rol en la app.** Un estudiante que escriba la dirección de una pantalla de profesor (`/create-schedule`, `/manage-schedules`, `/students-list`) no es bloqueado por el enrutador; sólo lo frena el servidor. Prioridad Media, esfuerzo S. (`app_router.dart`)

## 4) Qué falta (lo que un club de tenis o pádel esperaría)

- **Política de cancelación y reembolso** visible antes de reservar (Alta, M).
- **Recordatorios** de clase o cancha (aviso 24 h y 2 h antes) (Alta, M). No encontré ningún envío de recordatorios en el código.
- **Lista de espera** cuando no hay horario libre, con aviso al liberarse (Media, M).
- **Reservas recurrentes** ("todos los martes a las 7") (Media, L).
- **Vista de disponibilidad por día** de todas las canchas, tipo calendario (Media, M).
- **Jugar con otros**: invitar compañeros a una cancha y dividir el pago, clave en pádel (dobles) (Media, L).
- **Buscar rival / partido abierto** con nivel parecido (Media, L).
- **Reprogramar** una clase sin cancelarla (Media, M).
- **Calificar al profesor** después de una clase (Baja, S).
- **Comprobante o recibo** descargable de pagos (Baja, S).
- **Borrar cuenta y datos propios** (Media, S).

## 5) Riesgos

- Dinero: reservas sin cobrar, deuda acumulada y sin forma de cancelar ni de reembolso claro.
- Doble reserva: la confirmación de pago usa consultas cada 2 segundos; si dos personas eligen el mismo horario a la vez, no verifiqué si el servidor lo evita (`por verificar`).
- Datos de otros: la mayoría de rutas piden el centro por cabecera; `por verificar` que ninguna deje ver datos de otro centro.
- Ranking y torneos manipulables (problemas 2 y 3).
- Pago en línea: si el pago queda "en verificación", el estudiante sólo recibe un mensaje y debe revisar su saldo más tarde (`my_balance_screen.dart`).
