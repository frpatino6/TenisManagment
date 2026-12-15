# Informe ejecutivo de producto: CourtHub (Tennis Management)

Fecha: 2026-12-10. Consolida las revisiones de estudiante, profesor, administrador del club y super administrador/acceso. Todo sale del código; no se probó en teléfono real. Lo no confirmado va como "por verificar".

## 1) Resumen en 10 líneas

1. La base sirve: reservar, cobrar con saldo, torneos y ranking existen, y las canchas ya distinguen tenis y pádel.
2. Estudiante: puede reservar y recargar, pero NO puede cancelar (el botón dice "en desarrollo") y el ranking se puede manipular.
3. Profesor: crea horarios en bloque y cobra clases, pero cualquier profesor puede borrar horarios de otro y las ganancias salen infladas.
4. Administrador del club: ve solo su centro (bien), pero no hay devoluciones, ni historial de saldos, ni forma de bloquear canchas o crear reservas.
5. Super administrador: no tiene ninguna pantalla; todo depende de una persona técnica.
6. Acceso: un club nuevo deja a su administrador sin forma clara de entrar; quien se registra con Google queda siempre como alumno.
7. Dinero: hay cobros marcados como pagados sin serlo, multas ficticias y pagos online aceptados sin firma.
8. No hay avisos ni recordatorios en ningún rol: cancelar una clase no le llega a nadie.
9. El producto habla solo de tenis (landing, textos, especialidades) aunque debe servir igual para pádel.
10. Veredicto: buena base, NO lista para cobrar a clubes con tranquilidad. Con 2 o 3 semanas de arreglos de permisos y dinero (olas 1 y 2) queda presentable.

## 2) Lo más urgente

**Seguridad y permisos**

1. **Pago online sin firma obligatoria.** Qué pasa: el aviso de Wompi se acepta aunque no traiga firma. Importa: alguien podría simular un pago aprobado. Arreglo: rechazar siempre si falta firma o clave. Alta, S.
2. **Un profesor puede borrar o bloquear horarios de otro.** Importa: pueden vaciarle la agenda a un colega, incluso de otro club. Arreglo: comprobar dueño y club. Alta, S.
3. **Torneos sin control de rol en el servidor.** Un estudiante con conocimientos podría crear o alterar torneos (por verificar en el detalle). Arreglo: solo administrador del club. Alta, S.
4. **Ranking manipulable.** Cualquiera registra un resultado y el ranking cambia al instante. Arreglo: que el rival confirme o que valide el club. Alta, M.
5. **Registro con Google siempre crea alumno.** El profesor queda mal clasificado y ve pantallas que no son suyas. Arreglo: preguntar el rol antes. Alta, M.
6. **Super administrador cae en la pantalla de alumno.** Arreglo: pantalla simple "Esta cuenta se gestiona desde el panel del dueño". Alta, S.

**Dinero**

7. **Estudiante no puede cancelar.** Queda atrapado y llama al club. Arreglo: cancelación con regla de tiempo y devolución al saldo. Alta, M.
8. **Cancelar una reserva pagada no devuelve nada** (admin) y la multa del profesor se registra como cobrada sin cobrarse. Arreglo: preguntar "devolver al saldo sí/no", multa como pendiente y saldo recalculado. Alta, M.
9. **Ganancias del profesor suman pagos pendientes.** Ve más dinero del real. Arreglo: sumar solo lo cobrado y mostrar "por cobrar" aparte. Alta, S.
10. **Ajustes de saldo sin historial.** Dinero sin rastro. Arreglo: guardar quién, cuándo, cuánto y por qué, y mostrarlo. Alta, M.
11. **Cobro manual de un toque.** Caja descuadrada. Arreglo: pedir método y nota, guardar quién confirmó. Media, S.

**Cosas rotas o a medias**

12. **El administrador de un club nuevo no puede entrar** (correo de activación pendiente). Arreglo: correo de bienvenida con enlace para crear contraseña. Alta, M.
13. **Borrar una cancha con reservas futuras.** Arreglo: bloquear el borrado y ofrecer "desactivar". Alta, S.
14. **Cancelaciones sin aviso al estudiante.** Alta, M (depende de la ola de avisos).
15. **Completar o cancelar clases sin validar estado** (se puede cobrar dos veces o borrar historial). Media, S.
16. **Botones que no hacen nada**: Perfil del estudiante, Contactar, Ver Clases, Exportar, Compartir, Confirmar/Cancelar clase del profesor. Arreglo: ocultar o terminar. Media, S.
17. **Activar cobros online depende del equipo técnico.** Arreglo: sección "Cobros online" en la configuración del club. Alta, M.

## 3) Lo que falta para un club de tenis o pádel

- **Política de cancelación y reembolso** configurable (por ejemplo, gratis hasta 24 h antes) y visible antes de reservar. Alta, M.
- **Avisos y recordatorios** (24 h y 2 h antes, cancelaciones, pagos pendientes). No existe ningún envío hoy. Alta, M.
- **Crear reservas desde el administrador** (cliente que llama o llega). Alta, M.
- **Bloquear canchas** (lluvia, mantenimiento, torneo) y bloquear rango de vacaciones al profesor. Alta, M.
- **Reservas recurrentes** ("todos los martes a las 7"). Alta, M/L.
- **Vista de disponibilidad por cancha y hora** (calendario en columnas). Media, M/L.
- **Lista de espera** con aviso al liberarse un horario. Media, M.
- **Pádel de verdad**: deporte del club, precios por tipo de cancha, 4 jugadores, invitar compañeros y dividir el pago, especialidades y textos neutros. Media, M/L.
- **Clases grupales con cupo y lista de inscritos.** Media, L.
- **Reportes**: ocupación por cancha/hora, ingresos por deporte, exportar a Excel, resumen del día. Media, M.
- **Rol de recepción** con permisos limitados. Media, L.
- **Planes y estado de suscripción por club** (prueba, pagado, vencido). Alta, L.
- **Alta guiada de un club nuevo** (logo, horarios, canchas, precios, invitar profesores). Alta, M.
- **Asistencia y notas por clase, calificar al profesor, recibos, reprogramar, buscar rival, borrar mi cuenta.** Media/Baja, S a L.

## 4) Duplicados unificados

- **Cancelación y reembolso**: aparece en estudiante, profesor y admin. Un solo tema: política + cancelación del estudiante + devolución + multa.
- **Recordatorios y avisos**: en los cuatro informes. Una sola pieza de avisos.
- **Pádel / textos de tenis**: estudiante (8), profesor (10), admin (7), super admin (P11). Un solo tema: deporte del club.
- **Reservas recurrentes, lista de espera, calendario por cancha**: pedidos por estudiante, profesor y admin.
- **Rutas duplicadas en el servidor** (estudiante y profesor): limpiar una sola vez.
- **Botones "próximamente"** (estudiante y profesor).
- **Dos "facturación" / dos fuentes de ganancias** que pueden no coincidir (admin 12, profesor 12).
- **Dos caminos de registro** y reglas de contraseña distintas (super admin P7).
- **Falta de historial de dinero** (saldos, cobros manuales, multas): un solo tema de trazabilidad.

## 5) Propuesta de specs, en olas

**Ola 1 (primeras 1 a 2 semanas): cerrar huecos de seguridad y cosas rotas**
- **001-seguridad-permisos**: firma Wompi obligatoria, dueño del horario, rol en torneos, pantalla para super admin, control de roles en el enrutador, rutas duplicadas. Alta, S/M.
- **002-acceso-y-registro**: rol en registro con Google, bienvenida al administrador del club, mensaje de profesor "pendiente de invitación", unificar registro. Alta, M.
- **003-limpieza-pantallas-medias**: ocultar o terminar botones, errores en lenguaje simple, perfil del estudiante. Media, S.

**Ola 2 (semanas 2 a 4): dinero confiable**
- **004-cancelacion-y-reembolsos**: política configurable, cancelación del estudiante, devolución, multa pendiente, validación de estados. Alta, L.
- **005-trazabilidad-de-dinero**: historial de saldos, cobro manual con método y nota, ganancias reales, una sola cifra de facturación. Alta, M.
- **006-avisos-y-recordatorios**: notificaciones y correo (cancelación, recordatorio 24 h/2 h, pago pendiente). Alta, M.

**Ola 3 (semanas 4 a 7): operación del club**
- **007-gestion-canchas**: bloqueo de canchas, no borrar con reservas, calendario por cancha, reservar desde el administrador. Alta, L.
- **008-cobros-online-autoservicio**: configurar Wompi desde la app. Alta, M.
- **009-confianza-ranking-torneos**: confirmación del rival y validación. Alta, M.
- **010-resumen-y-reportes-club**: resumen del día, ocupación, exportar. Media, M.

**Ola 4 (semanas 7 a 10): negocio y crecimiento**
- **011-panel-del-dueno**: clubes, prospectos de la landing, métricas separadas por cobrado/pendiente, versión mínima, auditoría. Alta, L.
- **012-planes-y-suscripcion** y **013-alta-guiada-club**. Alta, L y M.
- **014-multideporte**: deporte del club, precios por tipo de cancha, textos, especialidades, landing neutral. Media, L.

**Ola 5 (después)**
- **015-reservas-recurrentes-y-espera**, **016-jugar-con-otros-padel** (invitar, dividir pago, rival), **017-clases-grupales-cupo**, **018-rol-recepcion**, **019-mejoras-estudiante** (calificar, recibos, reprogramar, borrar cuenta). Media, L cada una.

## 6) Decisiones del dueño

1. **Política de cancelación**: ¿plazo único del producto o configurable por club? ¿cuánto se devuelve y cuándo hay multa?
2. **¿Quién cancela y quién paga la multa?** Hoy el profesor puede multar al estudiante aunque cancele él.
3. **Multideporte**: ¿el deporte es dato del club (tenis, pádel o ambos) o de cada cancha y clase? ¿Precios por deporte?
4. **Pagos sin Wompi**: ¿se permite reservar sin cobrar y dejar deuda, o se exige saldo?
5. **Ranking**: ¿confirma el rival, el profesor o el club?
6. **Planes y cobro a clubes**: ¿cuándo se cobra suscripción y qué pasa con un club que no paga (desactivar)?
7. **Roles nuevos**: ¿recepción? ¿más de un administrador?
8. **Prioridad de negocio**: ¿se prefiere terminar seguridad y dinero antes de vender más clubes, o vender y arreglar en paralelo?
9. **Registro público de profesores**: ¿solo por invitación (hoy) o también abierto con aprobación?

## 7) Cosas por verificar

- Si el servidor evita que dos personas reserven el mismo horario a la vez.
- Que ninguna ruta deje ver datos de otro club (la mayoría usa cabecera de centro).
- Qué versión de las rutas del profesor responde en producción.
- Si torneos revisa el rol dentro de los casos de uso.
- Qué camino de registro usa la app en producción (servidor propio o Firebase) y si el rol de Google se corrige después.
- Qué pasa con alumnos y reservas al desactivar un club.
- Si el cobro online se configura por otro lugar fuera de la pantalla del administrador.
- Si las cifras de "facturación" y "ganancias" coinciden entre pantallas.
- Si la landing tiene botón para ingresar a la app.
- Pantalla de borrar cuenta y exportar datos (no se vio).
