# Revisión de producto: Administrador del centro (tenant admin)

Fecha: 2026-12-10. Revisado desde el código (`mobile/lib/features/tenant_admin/` y `backend/src/presentation/routes/tenant.ts`). No se probó la app en ejecución; lo que no se pudo confirmar se marca `por verificar`.

## 1) Qué puede hacer hoy este rol

Al entrar, el administrador va directo a su panel y no puede ver la pantalla de elegir centro (`app_router.dart`).

Panel principal (`tenant_admin_home_screen.dart`) con accesos a:

- **Reservas**: lista, calendario del día, estadísticas con facturación, detalle de cada reserva. Puede confirmar la reserva registrando el pago manual, o cancelarla con un motivo opcional.
- **Profesores**: lista con filtro activos/inactivos, invitar por email (con precios propios opcionales), activar/desactivar, ver detalle (perfil, agenda, estadísticas).
- **Canchas**: lista con búsqueda y filtros, crear, editar, activar/desactivar y eliminar. Tipo de cancha: Tenis, Padel o Multi-deporte, precio por hora, descripción y características.
- **Estudiantes**: lista con búsqueda, detalle con saldo, reservas recientes y ajuste de saldo (sumar, restar o fijar).
- **Pagos**: lista con filtros (estado, método, fecha, nombre), total recaudado, y confirmar cobros pendientes a mano. Distingue pagos online y manuales (Nequi, tarjeta, transferencia, monedero).
- **Reporte de deudas**: quién debe, cuánto, ordenado por saldo o por pendientes.
- **Torneos**: acceso a la sección de torneos.
- **Configuración del centro**: nombre, identificador, dirección, sitio web, logo, precios base (individual, grupal, cancha) y horario de apertura/cierre por día. También el tema de colores.

## 2) Qué funciona bien

- El administrador solo ve datos de su centro: todas las rutas exigen sesión, rol y centro (`tenant.ts`).
- Las canchas ya soportan tenis y padel en el dato (`tenant_create_court_screen.dart`, `CourtModel.ts`).
- Confirmar un cobro manual actualiza el saldo del estudiante automáticamente (`confirmManualPayment`).
- Cancelar una reserva libera el horario para que otro lo tome (`cancelBooking`).
- El reporte de deudas y el filtro de pagos ya cubren lo básico del día a día.
- Hay estados vacíos con texto útil ("Crea tu primera cancha para comenzar").

## 3) Problemas encontrados

1. **Eliminar una cancha la borra para siempre, aun con reservas.** Qué pasa: el borrado no revisa si hay reservas futuras. Importa: reservas que apuntan a una cancha inexistente y estudiantes que llegan a una cancha que ya no está. Arreglo: bloquear el borrado si hay reservas futuras y ofrecer "desactivar". Prioridad Alta, esfuerzo S. (`TenantAdminController.deleteCourt`, `tenant_courts_list_screen.dart`)
2. **Cancelar una reserva pagada no devuelve nada.** Qué pasa: solo cambia el estado y libera el horario. No hay devolución al saldo ni aviso de qué pasó con el dinero. Importa: el club y el estudiante discuten; el saldo queda mal. Arreglo: al cancelar preguntar "devolver al saldo del estudiante: sí/no" y registrarlo. Prioridad Alta, esfuerzo M. (`cancelBooking`, `tenant_booking_details_screen.dart`)
3. **Ajustar el saldo de un estudiante no deja historial.** Qué pasa: se suma o resta y el "motivo" solo va a un registro técnico, nadie lo puede ver. Importa: dinero sin rastro; imposible auditar un error o un fraude de un empleado. Arreglo: guardar cada ajuste (quién, cuándo, cuánto, motivo) y mostrarlo en el detalle del estudiante. Prioridad Alta, esfuerzo M. (`updateStudentBalance`, `tenant_student_details_screen.dart`)
4. **Confirmar un cobro es un solo toque, sin dato del pago.** Qué pasa: el pago se marca pagado sin registrar cómo pagó, quién lo recibió ni comprobante. Importa: caja descuadrada. Arreglo: pedir método y nota al confirmar, y guardar quién confirmó. Prioridad Media, esfuerzo S. (`confirmManualPayment`, `tenant_payments_list_screen.dart`)
5. **El administrador no puede configurar el cobro online (Wompi) desde la app.** Qué pasa: la pantalla de configuración no tiene datos de cobro. Importa: para activar pagos online hay que pedir ayuda técnica; cada club nuevo depende del equipo. Arreglo: sección "Cobros online" con las claves del club y un botón "probar conexión". Prioridad Alta, esfuerzo M. (`tenant_config_screen.dart`) `por verificar` si se hace desde otro lugar.
6. **El aviso de pago online acepta mensajes sin firma.** Qué pasa: la comprobación de autenticidad solo corre si el mensaje trae firma y el club tiene clave. Importa: alguien podría simular un pago aprobado. Arreglo: rechazar siempre si falta la firma o la clave. Prioridad Alta, esfuerzo S. (`WompiAdapter.validateTransaction`)
7. **Textos fijos de "tenis" y precios sin deporte.** Qué pasa: servicios "Clase Individual / Grupal / Alquiler de Cancha" no distinguen deporte y el precio base es uno solo por servicio. Importa: un club con tenis y padel cobra distinto y hoy no puede. Arreglo: precio por tipo de cancha (tenis, padel). Prioridad Media, esfuerzo M. (`tenant_config_screen.dart`, `tenant_create_court_screen.dart`)
8. **El tipo de cancha no se ve donde se reserva ni en el calendario.** Qué pasa: el calendario del administrador muestra estudiante y estado, no la cancha ni el deporte. Importa: no se puede ver de un vistazo qué cancha está libre. Arreglo: vista de canchas en columnas por hora. Prioridad Media, esfuerzo L. (`tenant_booking_calendar_screen.dart`)
9. **No hay confirmación de "estás en el centro correcto" ni de cambios sin guardar** en configuración; horarios y datos se guardan por separado, fácil perder cambios. Arreglo: avisar al salir con cambios sin guardar. Prioridad Baja, esfuerzo S. (`tenant_config_screen.dart`)
10. **Mensajes de error técnicos** (`Error al guardar: ${e}`) llegan tal cual al usuario. Arreglo: textos simples ("No se pudo guardar, intenta de nuevo"). Prioridad Baja, esfuerzo S. (varias pantallas)
11. **Respuestas de error inconsistentes**: el backend responde `{ error: ... }` en vez del formato acordado `{ success, message }`. Importa: mensajes que la app puede no mostrar bien. Prioridad Baja, esfuerzo M. (`TenantAdminController`)
12. **Dos "Facturación"**: aparecen en el panel y en estadísticas con datos de fuentes distintas (`por verificar` si coinciden). Prioridad Media, esfuerzo S. (`tenant_admin_home_screen.dart`, `tenant_booking_stats_screen.dart`)

## 4) Qué falta

- **Crear una reserva desde el administrador** (cliente que llama o llega al club). Hoy solo puede confirmar o cancelar. Alta, M.
- **Política de cancelación y devoluciones** configurable (por ejemplo: gratis hasta 24 horas antes). Alta, M.
- **Bloquear canchas** por mantenimiento, lluvia o torneo. Alta, M.
- **Reservas recurrentes** (misma cancha cada semana) para clases fijas o socios. Media, L.
- **Lista de espera** cuando una hora está llena, con aviso automático si se libera. Media, L.
- **Recordatorios** automáticos de reserva y de pago pendiente. Media, M.
- **Reporte de ocupación por cancha y por hora** y de ingresos por deporte, con exportar a Excel. Media, M. (el servidor ya tiene datos de ocupación; la app no los muestra)
- **Panel con resumen del día** (reservas de hoy, cobros pendientes, canchas libres) en lugar de solo accesos. Media, S.
- **Más de un administrador o rol "recepción"** con permisos limitados (sin ajustar saldos ni borrar canchas). Media, L.
- **Fotos y reglas de cada cancha** (cubierta, superficie, iluminación). Baja, S.
- **Cuenta de otros deportes** con nombre del deporte configurable por centro, para no depender de la palabra "tenis". Baja, M.

## 5) Riesgos

- **Dinero**: sin historial de saldos (3), sin devoluciones (2), cobro manual sin trazabilidad (4) y aviso Wompi sin firma obligatoria (6).
- **Reservas dobles o perdidas**: borrar canchas con reservas (1) y no poder bloquear canchas.
- **Permisos**: un único tipo de administrador con poder total sobre dinero y canchas (falta rol de menor acceso).
- **Datos de otro centro**: no se encontró fuga; las rutas filtran por centro. Los números de resumen del panel (`getMetrics`, `analytics/overview`) `por verificar` caso por caso.
- **Soporte**: activar cobros online depende del equipo técnico (5).

## Orden sugerido

1. Firma Wompi obligatoria (6), bloquear borrado de cancha con reservas (1).
2. Historial de saldos (3), devoluciones al cancelar (2).
3. Configurar cobros online desde la app (5), crear reserva desde el administrador, bloquear canchas.
4. Resumen del día, reportes de ocupación, precios por deporte (7).
