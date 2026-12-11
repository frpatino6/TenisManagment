# Revisión de producto: rol Profesor

Fecha: 2026-12-10. Revisado desde el código (pantallas del profesor y sus servicios). Nada fue probado en un teléfono real. Lo que no se pudo confirmar va marcado como `por verificar`.

## 1) Qué puede hacer hoy este rol

Pantallas y flujos:

- Inicio del profesor: saludo, resumen rápido (estudiantes, clases de hoy, ganancias), lista de "Horarios de hoy", ganancias del mes y accesos directos. Menú con Perfil, Tema y Cerrar sesión. (professor_home_screen)
- Mis Horarios: ver sus horarios por día, bloquear y desbloquear, eliminar, completar una clase, cancelar una reserva. (manage_schedules_screen, schedule_widget)
- Crear Horario: elegir fecha o rango, hora de inicio y fin, duración de cada bloque, cancha opcional; crea muchos horarios de una vez y muestra los conflictos. (create_schedule_screen)
- Mis Estudiantes: lista con buscador. (students_list_screen)
- Perfil del estudiante: contacto, balance, fecha de alta. Los botones "Contactar" y "Ver Clases" dicen "próximamente". (student_profile_screen)
- Precios: precio por hora de clase individual, grupal y alquiler de cancha; restablecer a precios base. (pricing_config_screen)
- Analytics: tarjetas de ingresos, reservas, estudiantes y ocupación, con gráficos y detalle. "Exportar" y "Compartir" dicen "en desarrollo". (analytics_dashboard_screen, metric_detail_screen)
- Editar perfil: datos y especialidades. (edit_profile_screen)
- Selector de centro: cambiar entre centros donde trabaja. No puede unirse solo; necesita invitación del administrador. (tenant_selector_widget)
- Tema visual. (theme_settings)

## 2) Qué funciona bien

- Crear muchos horarios de una vez ahorra tiempo y avisa qué bloques chocan con otros. (create_schedule_screen)
- Al completar una clase se puede registrar el pago al momento o dejarlo pendiente, y el saldo del estudiante se actualiza. (schedule_widget, completeClass)
- Evita cobrar dos veces la misma clase si ya hay un pago registrado. (completeClass)
- Los precios del profesor se pueden personalizar y volver a los base. (pricing_config_screen)
- Unirse a un centro está bloqueado sin invitación: buen control de acceso. (joinTenant)
- Mensajes claros cuando no hay datos o hay errores, con botón de reintentar. (students_list_screen)

## 3) Problemas encontrados

1. **Cualquier profesor puede borrar o bloquear horarios de otro profesor.**
   Qué pasa: al eliminar, bloquear o desbloquear un horario, el sistema no comprueba que el horario sea del profesor que lo pide. Completar y cancelar reservas sí lo comprueban.
   Por qué importa: un profesor (o alguien con una cuenta) podría vaciar la agenda de otro. Riesgo de datos entre profesores y entre centros.
   Cómo se arregla: comprobar que el horario pertenece al profesor y al centro, igual que ya se hace al completar. (deleteSchedule, blockSchedule, unblockSchedule)
   Prioridad: Alta. Esfuerzo: S.

2. **Las ganancias suman pagos que aún no se cobraron.**
   Qué pasa: el resumen de ganancias suma todos los pagos, incluidos los "pendientes". El total histórico además ignora el centro seleccionado.
   Por qué importa: el profesor ve más dinero del que realmente tiene. Genera desconfianza y reclamos.
   Cómo se arregla: sumar solo pagos cobrados y mostrar aparte "por cobrar". Que el total respete el centro. (getEarningsStats, earnings_widget)
   Prioridad: Alta. Esfuerzo: S.

3. **Botones "Confirmar clase" y "Cancelar clase" no hacen nada real.**
   Qué pasa: el servidor responde "ok" pero no guarda ningún cambio.
   Por qué importa: si algún día se conectan a una pantalla, el profesor creerá que confirmó o canceló y no será cierto.
   Cómo se arregla: implementarlos de verdad o retirarlos. Hoy la cancelación real es "cancelar reserva". (confirmClass, cancelClass)
   Prioridad: Media. Esfuerzo: S (retirar) o M (implementar).

4. **Al cancelar una reserva el estudiante no recibe aviso.**
   Qué pasa: se cancela y el horario queda libre, pero no hay notificación ni correo al estudiante (no encontré ningún envío de avisos en el sistema).
   Por qué importa: el estudiante llega a la cancha y no hay clase.
   Cómo se arregla: aviso automático al estudiante con el motivo. (cancelBooking)
   Prioridad: Alta. Esfuerzo: M.

5. **La multa por cancelar se registra como "pagada" sin que nadie la pague.**
   Qué pasa: si el profesor pone una multa al cancelar, se crea un pago ya cobrado en efectivo. Además el saldo del estudiante no se recalcula en ese momento.
   Por qué importa: el dinero registrado puede no ser real y el saldo mostrado puede estar desfasado. Además es raro que el profesor multe al estudiante cuando es él quien cancela.
   Cómo se arregla: crear la multa como pendiente, recalcular saldo, y definir una política clara (ver sección 4). (cancelBooking)
   Prioridad: Alta. Esfuerzo: S.

6. **Se puede completar una clase varias veces o antes de que ocurra.**
   Qué pasa: no se valida que la clase ya haya empezado ni que no esté ya completada o cancelada.
   Por qué importa: pagos y estadísticas incorrectas.
   Cómo se arregla: permitir completar solo clases reservadas y ya iniciadas; bloquear el segundo intento. (completeClass)
   Prioridad: Media. Esfuerzo: S.

7. **Cancelar una reserva no valida el estado.**
   Qué pasa: se puede "cancelar" una clase ya completada o ya cancelada, y se libera el horario.
   Por qué importa: puede borrar el historial de una clase cobrada.
   Cómo se arregla: solo permitir cancelar reservas activas. (cancelBooking)
   Prioridad: Media. Esfuerzo: S.

8. **Doble definición de las rutas del profesor.**
   Qué pasa: las rutas del panel del profesor están declaradas en dos archivos distintos. Una versión corta no lee el centro activo; "Mis estudiantes" puede responder desde otra fuente según cuál se use. (professor-dashboard.ts, professorDashboard.ts, server.ts)
   Por qué importa: la lista de estudiantes puede mostrar datos de todos los centros o distintos a los de otra pantalla. `por verificar` cuál versión responde en producción.
   Cómo se arregla: dejar una sola definición.
   Prioridad: Media. Esfuerzo: S.

9. **Botones a medias en pantallas visibles.**
   Qué pasa: "Contactar" y "Ver Clases" (perfil del estudiante), "Exportar" y "Compartir" (analytics) muestran un aviso de que no existen aún.
   Por qué importa: parece una app sin terminar.
   Cómo se arregla: ocultarlos hasta que existan, o implementar "Contactar" (llamar o WhatsApp) y "Ver Clases" (historial con ese estudiante).
   Prioridad: Media. Esfuerzo: S (ocultar) / M (implementar).

10. **El producto está redactado solo para tenis.**
    Qué pasa: las especialidades del perfil son todas de tenis (Tenis Individual, Infantil, Competitivo, etc.) y hay textos como "Gestiona tus clases" sin mención al pádel. Las canchas sí aceptan pádel en el modelo. (edit_profile_screen, court_model)
    Por qué importa: un profesor de pádel no se reconoce en la app.
    Cómo se arregla: el centro elige su deporte (o ambos) y las especialidades y textos se adaptan; añadir especialidades de pádel.
    Prioridad: Media. Esfuerzo: M.

11. **Resumen de inicio muy simple.**
    Qué pasa: muestra números sueltos; no avisa de pagos pendientes, próximas clases sin confirmar ni alumnos con deuda.
    Por qué importa: el profesor entra y no sabe qué hacer primero.
    Cómo se arregla: tarjeta "Hoy" con próxima clase, y lista de pendientes de cobro.
    Prioridad: Baja. Esfuerzo: M. (professor_home_screen)

12. **La pantalla de Analytics es muy pesada para un profesor individual.**
    Qué pasa: tiene muchos gráficos y pasos de carga ("Conectando con el servidor"). `por verificar` si los datos coinciden con los de Ganancias, porque salen de cálculos distintos.
    Cómo se arregla: mostrar 4 cifras claras (cobrado, por cobrar, clases dadas, ocupación) y gráficos al tocar.
    Prioridad: Baja. Esfuerzo: M.

## 4) Qué falta (esperable en un club de tenis o pádel)

- Política de cancelación y reembolsos: plazo (por ejemplo 12 o 24 horas), quién cancela, multa automática y devolución. Hoy cada caso es manual. Prioridad Alta, esfuerzo M.
- Avisos y recordatorios (clase mañana, reserva nueva, cancelación) por notificación o correo. Prioridad Alta, esfuerzo M.
- Reservas recurrentes: el alumno que viene "todos los martes a las 18" debería quedar fijo. Prioridad Alta, esfuerzo M.
- Lista de espera: si un horario se cancela, ofrecerlo al siguiente interesado. Prioridad Media, esfuerzo M.
- Vista de calendario semanal con canchas ocupadas y libres, para evitar choques. Prioridad Media, esfuerzo M.
- Asistencia y notas por clase (llegó, faltó, qué se trabajó). Prioridad Media, esfuerzo M.
- Clases grupales con cupo y lista de inscritos; hoy el profesor no ve quién va. Prioridad Media, esfuerzo L.
- Cobro de deudas: lista de alumnos con saldo pendiente y botón de recordatorio. Prioridad Media, esfuerzo S/M.
- Vacaciones o días libres: bloquear un rango de fechas de una vez (hoy se bloquea horario por horario). Prioridad Media, esfuerzo S.
- Deporte por clase (tenis o pádel) y número de jugadores (pádel suele ser 4). Prioridad Media, esfuerzo M.
- Exportar ingresos a archivo para su contabilidad. Prioridad Baja, esfuerzo S.

## 5) Riesgos

- Dinero: ganancias infladas por pagos pendientes, multas registradas como cobradas, saldos que no se recalculan al cancelar.
- Permisos: borrar o bloquear horarios ajenos (problema 1). Es lo más urgente.
- Doble reserva: se valida conflicto al crear horarios; no se revisó si dos estudiantes pueden reservar el mismo horario a la vez. `por verificar`.
- Confianza del estudiante: cancelaciones sin aviso (problema 4).
- Datos entre centros: el total histórico y la lista de estudiantes pueden mezclar centros (problemas 2 y 8).
- Documentación y código: los textos de la app prometen funciones "próximamente" que no existen.

## Orden recomendado

1. Permisos de horarios ajenos (1).
2. Ganancias reales y multa como pendiente (2, 5).
3. Aviso de cancelación al estudiante y política de cancelación (4 y sección 4).
4. Validaciones de completar y cancelar (6, 7), limpiar rutas duplicadas (8).
5. Ocultar botones sin función (9) y adaptar textos a pádel (10).
