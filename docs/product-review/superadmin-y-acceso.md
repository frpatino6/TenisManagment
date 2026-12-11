# Revisión de producto: Super administrador y acceso (registro, ingreso, landing)

Fecha: 2026-12-10. Solo se reportó lo verificado en el código. Lo no confirmado va marcado como `por verificar`.

## Resumen en 5 líneas

- El super administrador existe solo en el servidor: no tiene ninguna pantalla en la app.
- Un super administrador que entra a la app cae en la pantalla de alumno.
- Crear un club nuevo deja al administrador del club sin forma clara de entrar.
- Las solicitudes de club que llegan desde la landing no se pueden ver ni gestionar en ningún lado.
- Registro e ingreso funcionan, pero tienen huecos (rol elegido por el usuario, avisos de versión, textos solo "tenis").

---

## 1) Qué puede hacer hoy este rol

### Super administrador (solo servidor, sin pantallas)
- Crear un club con nombre, dirección web, correo y nombre del administrador (`SuperAdminController.createTenant`, `/api/admin/tenants`).
- Ver la lista de clubes con conteos: reservas, horarios, pagos, profesores, alumnos (`listTenants`).
- Ver el detalle de un club y editarlo (`getTenant`, `updateTenant`).
- Activar y desactivar un club (`/tenants/:id/activate`, `/deactivate`).
- Ver métricas globales: clubes activos/inactivos, reservas, pagos, ingresos totales, usuarios (`getGlobalMetrics`).
- Nada de esto se puede hacer desde la app. Hoy solo se logra llamando al servidor a mano (`mobile/lib/features/` no tiene carpeta de super administrador; `app_router.dart` no tiene rutas para este rol).

### Registro e ingreso (común a todos)
- Ingreso con correo y contraseña, o con Google. Recuperar contraseña por correo (`login_screen.dart`, `auth_service.dart`).
- Registro eligiendo "Alumno" o "Profesor", con casilla de términos obligatoria (`register_screen.dart`).
- Tras entrar, el sistema envía a cada rol a su inicio: administrador del club, profesor, o alumno (que elige club si no tiene uno favorito) (`app_router.dart`, `select_tenant_screen.dart`).
- La app avisa si hay que actualizar a una versión mínima (`update_check_service.dart`, `/api/config/version`).

### Landing (web de presentación)
- Páginas: inicio, blog, privacidad, términos (`landing/src/app/app.routes.ts`).
- Inicio con calculadora de salud financiera, planes y precios, preguntas frecuentes, formulario "Activa tu club" (`lead-gen.ts`, `pricing.html`).
- El formulario guarda la solicitud y envía un correo de aviso al equipo (`PublicController.createLead`).

---

## 2) Qué funciona bien

- Los permisos del super administrador están bien protegidos: solo ese rol entra a las rutas de administración (`routes/admin.ts`, `requireSuperAdmin`).
- Al crear un club se valida que el correo y la dirección no estén repetidos (`TenantService.createTenant`).
- El registro público no permite crearse como administrador: solo alumno o profesor (`dtos/auth.ts`).
- Hay límite de intentos en ingreso y registro (`routes/auth.ts`).
- Los mensajes de error de ingreso con Google vs. contraseña son claros (`auth_service.dart`).
- El profesor no ve la pantalla de elegir club; el administrador del club tampoco (`app_router.dart`).
- La landing ya menciona "tenis y padel" en la sección de problemas (`proof.html`).

---

## 3) Problemas encontrados

**P1. El super administrador no tiene pantallas.**
- Qué pasa: el dueño del producto no puede ver clubes, crear uno ni apagar uno desde la app. Todo exige herramientas técnicas.
- Por qué importa: cada alta de cliente depende de una persona técnica. No escala.
- Cómo se arregla: una sección "Panel del dueño" con lista de clubes, botón crear, activar/desactivar y las métricas globales que ya existen en el servidor.
- Prioridad: Alta. Esfuerzo: L. Beneficio: poder dar de alta y soporte a clubes sin ayuda técnica. (`routes/admin.ts`, `app_router.dart`)

**P2. Un super administrador que entra a la app ve la pantalla de alumno.**
- Qué pasa: después de ingresar, el sistema solo conoce tres casos (administrador de club, profesor, alumno). El resto va a la pantalla de alumno por defecto; puede quedar con "elegir club" sin sentido.
- Por qué importa: parece un error y es confuso; además muestra acciones que no le corresponden.
- Cómo se arregla: mientras no exista el panel (P1), mostrar una pantalla simple "Esta cuenta se gestiona desde el panel del dueño" con botón de cerrar sesión.
- Prioridad: Alta. Esfuerzo: S. (`app_router.dart`, comentario "Default fallback")

**P3. El administrador de un club nuevo no puede entrar fácilmente.**
- Qué pasa: al crear el club se crea al administrador sin contraseña y sin aviso. El correo de activación está pendiente (marcado "TODO" en el código). Para entrar tendría que "recuperar contraseña" o usar Google, sin que nadie se lo diga.
- Por qué importa: el primer contacto con el cliente de pago es una puerta cerrada.
- Cómo se arregla: enviar un correo de bienvenida con enlace para crear su contraseña; mostrarle al dueño un aviso "correo enviado".
- Prioridad: Alta. Esfuerzo: M. (`TenantService.createTenant`)

**P4. Las solicitudes de la landing se pierden en una caja sin pantalla.**
- Qué pasa: el formulario guarda el prospecto y manda un correo. No hay lista de prospectos ni estados (nuevo, contactado, activado). El mensaje al visitante dice "un agente activará tu club en breve", pero no hay forma de hacerlo desde un lugar.
- Por qué importa: se pueden olvidar solicitudes; no se mide cuántas se convierten en clientes.
- Cómo se arregla: lista de prospectos dentro del panel del dueño, con botón "Crear club con estos datos" (une P1 con P4).
- Prioridad: Media. Esfuerzo: M. (`routes/public.ts`, `lead-gen.ts`)

**P5. Registro con Google siempre crea un alumno.**
- Qué pasa: quien entra con Google desde "Registrarse" siempre queda como alumno, aunque haya elegido "Profesor" (el servidor asigna alumno por defecto). Un profesor real queda mal clasificado.
- Por qué importa: el profesor ve pantallas de alumno y abandona.
- Cómo se arregla: pedir el rol antes del botón de Google, o preguntar el rol en el primer ingreso. Prioridad: Alta. Esfuerzo: M. (`FirebaseAuthController.verifyToken`, `register_screen.dart`) `por verificar`: si la app corrige el rol después con otra llamada.

**P6. Profesor se registra sin club y depende de una invitación.**
- Qué pasa: el registro dice que el profesor entra por invitación del administrador, pero la pantalla de registro no lo explica. El profesor llega a su inicio sin saber qué falta.
- Por qué importa: el profesor se queda esperando sin saber a quién pedir acceso.
- Cómo se arregla: mensaje claro "Pide a tu club que te invite con este correo" y estado "pendiente de invitación". Prioridad: Media. Esfuerzo: S. (`register_screen.dart`, `tenant_invite_professor_screen.dart`)

**P7. Registro por el servidor propio exige solo 6 caracteres de contraseña, sin verificar correo.**
- Qué pasa: la contraseña mínima es débil y el correo no se confirma. `por verificar`: cuál de los dos caminos (servidor propio o Firebase) usa la app en producción.
- Por qué importa: cuentas falsas y riesgo de acceso.
- Cómo se arregla: unificar en un solo camino de registro y exigir correo verificado antes de reservar. Prioridad: Media. Esfuerzo: M. (`dtos/auth.ts`, `AuthController.register`, `auth_service.dart`)

**P8. Avisos de versión sin dueño.**
- Qué pasa: la versión mínima de la app se guarda en la base de datos y solo se cambia a mano. No hay pantalla para el super administrador.
- Por qué importa: forzar una actualización urgente exige acceso técnico.
- Cómo se arregla: pantalla "Versión de la app" en el panel del dueño. Prioridad: Baja. Esfuerzo: S. (`SystemConfigController.getVersionInfo`)

**P9. Clubes desactivados: efecto poco claro.**
- Qué pasa: al desactivar un club desaparece de la lista pública de clubes. `por verificar`: qué pasa con alumnos y profesores que ya estaban dentro, y con reservas futuras.
- Por qué importa: un club moroso apagado por error deja a mucha gente sin servicio.
- Cómo se arregla: confirmación con mensaje "afectará a N alumnos y N reservas" y motivo anotado. Prioridad: Media. Esfuerzo: S. (`SuperAdminController`, `getPublicTenants`)

**P10. Métricas globales incompletas y pesadas.**
- Qué pasa: los ingresos suman todos los pagos de todos los clubes, sin separar pagados de pendientes ni por moneda; la lista de clubes hace varias consultas por cada club.
- Por qué importa: cifras engañosas y lentitud al crecer.
- Cómo se arregla: separar cobrado/pendiente, ingresos por mes y por club; calcular las cifras en una sola consulta. Prioridad: Media. Esfuerzo: M. (`getGlobalMetrics`, `listTenants`)

**P11. Landing y precios hablan casi solo de tenis.**
- Qué pasa: "tenis" aparece unas 135 veces y "padel" una sola; el nombre del color de marca y los textos son de tenis. El producto debe servir igual para pádel.
- Por qué importa: un club de pádel no se siente destinatario.
- Cómo se arregla: textos neutros ("tu club de tenis o pádel"), un bloque de pádel (pistas, partidas de 4, americanas) y capturas con ambos deportes. Prioridad: Media. Esfuerzo: S–M. (`landing/src/app/features/landing/components/*`)

**P12. Mensaje del formulario promete más de lo que hay.**
- Qué pasa: "Un agente activará tu club en breve" sin plazo ni confirmación por correo al visitante. El aviso de éxito desaparece a los 5 segundos.
- Por qué importa: el visitante duda si se envió.
- Cómo se arregla: mensaje fijo con plazo ("te escribimos en 24 horas") y correo automático de confirmación. Prioridad: Baja. Esfuerzo: S. (`lead-gen.ts`)

**P13. La landing no lleva a la app.**
- Qué pasa: `por verificar` si hay botones "Abrir app / Descargar". En lo leído solo hay formulario, planes y blog.
- Por qué importa: un cliente que ya tiene cuenta no encuentra por dónde ingresar.
- Cómo se arregla: botón "Ingresar" visible en la cabecera hacia la web de la app y enlaces a las tiendas. Prioridad: Media. Esfuerzo: S.

---

## 4) Qué falta

- Panel del dueño en la app (clubes, prospectos, métricas, versión). Alta / L.
- Entrar "como" un club para dar soporte (ver lo que ve su administrador), con registro de quién lo hizo. Media / M.
- Planes y cobro por club: hoy la landing vende planes, pero no hay estado de suscripción (prueba, pagado, vencido) ni fecha de corte en el club. Alta / L.
- Deporte del club (tenis, pádel o ambos) como dato del club para ajustar textos, tipos de cancha y reglas (parejas, 4 jugadores). Media / M.
- Alta guiada de un club nuevo: asistente de 5 pasos (logo, horarios, canchas, precios, invitar profesores) para que el administrador no empiece con todo vacío. Alta / M.
- Registro de actividad del dueño: quién creó, apagó o editó un club. Media / S.
- Cambio de administrador de un club (si el dueño del club se va). Media / S.
- Aviso al alumno al registrarse: verificar correo y explicar "elige tu club". Media / S.
- Baja de cuenta y exportar mis datos (privacidad). Media / M. `por verificar`: no se vio pantalla.
- Notificaciones y avisos globales a todos los clubes (mantenimiento, novedades). Baja / M.
- Panel de salud: clubes sin actividad en 30 días (riesgo de abandono). Media / M.

---

## 5) Riesgos

- **Dinero**: los ingresos globales no distinguen cobrado de pendiente; el dueño puede decidir con cifras incorrectas. Sin estado de suscripción, no hay forma de cortar a un club que no paga.
- **Datos de otro club**: el super administrador ve todo por diseño. Sin registro de actividad no se puede auditar quién tocó qué. Alta si crece el equipo.
- **Cuentas**: un administrador de club creado sin contraseña ni verificación queda en un estado raro; quien tenga acceso al correo y a Google podría reclamarlo. Ver P3.
- **Roles**: registro con Google asigna alumno siempre (P5); un profesor mal clasificado puede ver datos de alumno.
- **Dos caminos de registro** (servidor propio y Firebase) con reglas distintas de contraseña y verificación (P7).
- **Documentación vs. código**: la landing promete "activamos tu club en breve" y el servidor no tiene el correo de activación (P3, P12).
- **Soporte**: todo trabajo del dueño depende de una persona técnica con acceso directo al servidor y a la base de datos.

## Prioridades sugeridas (orden de trabajo)

1. P2 (S) y P3 (M): que nadie quede en pantallas equivocadas ni sin acceso.
2. P5 (M): corregir rol al registrarse con Google.
3. P1 + P4 (L): panel del dueño con clubes y prospectos.
4. P11 (S–M): landing neutral tenis/pádel.
5. Alta guiada del club y estado de suscripción (M / L).
