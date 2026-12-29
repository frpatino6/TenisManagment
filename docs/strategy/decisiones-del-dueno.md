# Decisiones del dueño (sección 6 del informe de producto)

Fecha: 2026-12-10. Autor: CEO (con criterio de product-owner). Estado de todas: **Propuesta, pendiente de confirmar por el dueño**.
Regla: lo difícil de revertir (política de cancelación, dinero, datos) se confirma por escrito antes de prometerlo a un club. Ninguna cifra de precio aquí es dato de mercado; son estimaciones a validar con clubes.

Actualización 2026-12-28: el dueño delegó las respuestas al agente product-owner; sus recomendaciones se adoptan como decisión confirmada. Las decisiones abajo marcadas como "Confirmada (2026-12-28)" son las vigentes.

| # | Decisión | Respuesta | Por qué | Specs afectadas | Estado |
|---|---|---|---|---|---|
| 1 | Política de cancelación | Configurable por club con una sola variable: horas de plazo. Por defecto 24 h, mínimo 2 h, máximo 72 h. Dentro del plazo: devolución completa al **saldo del club** (no a tarjeta), también si se pagó en efectivo o transferencia. Fuera del plazo: sin devolución. La multa por no presentarse queda **fuera** de la primera versión. | Una variable es fácil de explicar al club. Devolver al saldo no toca Wompi y reduce riesgo legal. Sin multa en v1 evita disputas con alumnos reales. | 004 (preguntas 1 a 4), 005, 006, 015 | Propuesta, pendiente de confirmar por el dueño |
| 2 | Quién cancela y quién paga la multa | Si cancela el profesor o el club: siempre devolución completa y nunca multa al estudiante. El profesor no puede multar. La multa (cuando exista, después del piloto) solo por no presentarse, la marca el administrador, queda como deuda pendiente y no se cobra sola. | Hoy el profesor puede multar aunque cancele él: es injusto y es el primer reclamo que llegaría al club. | 004, 005, 001 (permisos del profesor), 018 (recepción) | Propuesta, pendiente de confirmar por el dueño |
| 3 | Multideporte | El deporte es dato de la **cancha y la clase**, no solo del club. Precio por tipo de cancha. Antes del piloto solo textos neutros (sin "tenis" fijo). 014 no se construye hasta hablar con 5 clubes, idealmente 2 de pádel. | Un club puede tener canchas de tenis y de pádel; dato por club se rompería. Pero invertir sin ver interés de clubes de pádel es apostar. | 014, 016, 003 (textos neutros), 013 | Confirmada (2026-12-28) |
| 4 | Pagos sin Wompi | Se exige saldo suficiente para reservar. Sin deuda. Excepción: el administrador registra un pago manual (efectivo o transferencia) con método y nota, que acredita saldo o marca la reserva como pagada. | El club no tiene cómo cobrar deudas desde la app. Saldo siempre >= 0 simplifica el historial de dinero. | 005 (pregunta 1), 007 (reserva desde admin: cobra al saldo o queda como cobro manual), 008 | Propuesta, pendiente de confirmar por el dueño |
| 5 | Ranking: quién confirma | Confirma el rival. Si no responde en 48 h, valida el club. No se recalcula el ranking histórico. Para el piloto: **ocultar el ranking** con una bandera por club. | El rival es quien tiene incentivo a corregir; el club es el respaldo. El ranking no es lo que compra el primer club. | 009, 003 (ocultar), 001 (roles de torneos) | Confirmada (2026-12-28) |
| 6 | Planes y cobro a clubes | Piloto: cobro manual por transferencia mensual, un precio fijo por club (no por cancha), sin planes. El precio lo define el dueño tras 5 conversaciones con clubes. Planes y suscripción cuando haya 3 clubes pagando. Al no pagar: tras días de gracia, bloquear solo reservas nuevas; nunca borrar datos. Prueba de 30 días. | Con 1 a 3 clubes, una hoja de cálculo basta. Construir cobranza antes de tener un cliente es riesgo sin evidencia. | 012, 011, 013 | Confirmada (2026-12-28) |
| 7 | Roles nuevos | Piloto: un administrador por club (se permite un segundo solo si ya es trivial en el código). Recepción no se construye. | Ningún club ha pedido recepción todavía. Es L y exige decidir permisos de dinero. | 018, 004 (pregunta de recepción), 002 | Confirmada (2026-12-28) |
| 8 | Prioridad de negocio | Primero seguridad y dinero (001, 002, 004 y 005 mínimos, 006 mínimo, parte de 007), pero **vender en paralelo**: un club piloto con fecha desde la semana 1, avisado de que es prueba. Meta: un club usando y pagando en 4 a 5 semanas. | Terminar todo antes de vender retrasa lo que más importa: saber si alguien paga. Vender con huecos de dinero destruye la confianza: por eso esos van primero. | Todas; fija el orden 001, 002, 004, 005, 006, 007 parcial, 003 mínimo | Confirmada (2026-12-28) |
| 9 | Registro público de profesores | Solo por invitación del club, como hoy. Mensaje claro "pendiente de invitación" al que se registre solo. Abrirlo con aprobación del admin solo si un club lo pide. | Es lo más seguro y ya existe. Abrirlo trae spam y datos de gente sin vínculo con un club. | 002 (pregunta 1), 001 | Propuesta, pendiente de confirmar por el dueño |

## Acciones del dueño que no son de código (por verificar / hacer)

- Elegir proveedor de correo y poner credenciales en Render (006). Decidir si se paga plan de Render siempre activo o se usa un cron externo (006, pregunta 4). Ver Ronda 2, punto 6.
- Confirmar por escrito al club piloto la política de cancelación y que la devolución es a saldo, no a tarjeta.
- Agendar 5 conversaciones con clubes (2 de pádel) y fijar el precio piloto.

## Specs que quedan desbloqueadas si el dueño confirma

- **001 seguridad y permisos**: sí (lo único abierto es técnico: rutas duplicadas y rol de torneos; con decisión 9 y 5 queda claro).
- **002 acceso y registro**: sí (decisión 9). Falta solo el proveedor de correo.
- **003 limpieza de pantallas**: sí (ocultar ranking, textos neutros).
- **004 cancelación y reembolsos**: sí (decisiones 1 y 2).
- **005 trazabilidad de dinero**: sí (decisión 4).
- **006 avisos y recordatorios**: sí en alcance mínimo; falta decidir el correo (acción del dueño).
- **007 gestión de canchas**: sí en la parte mínima (no borrar con reservas futuras, bloquear sin cancelar reservas, reservar desde admin cobrando al saldo o como cobro manual).
- **009 ranking**: queda definida (decisión 5), pero se pospone; solo se hace la bandera para ocultarlo.
- **012 planes**: sigue **bloqueada a propósito**; las respuestas son de piloto manual. Se desbloquea al tener 3 clubes.
- **011, 013**: pospuestas; no dependen de más decisiones.
- **014, 016**: siguen bloqueadas hasta validar pádel con clubes.
- **015, 017, 018, 019**: pospuestas; 018 queda decidida como "no por ahora".
- **008**: pospuesta; el equipo configura Wompi a mano en el piloto.
- **010**: pospuesta.

## Ronda 2 (pendientes de specs)

Fecha: 2026-12-10. Todas las respuestas son propuesta. Las marcadas "supuesto, por verificar" dependen de un dato que solo tiene el dueño o de algo que hay que comprobar en el código o con un contador.

| Pendiente | Respuesta | Por qué | Specs afectadas | Estado |
|---|---|---|---|---|
| 1. Fórmula de dinero: ¿el saldo (wallet) cuenta como ingreso? | **No.** Cobrado = pagos `paid` con método distinto de `wallet`; la recarga cuenta al quedar `paid` (o al acreditarla el admin si fue efectivo o transferencia). Una devolución a saldo no baja lo cobrado; se muestra aparte "saldo a favor de alumnos" (lo que el club debe). Un solo servicio calcula todo (`MoneyReportService`). Supuesto, por verificar: el dueño acepta que "devolver a saldo" no resta ingreso. | Si el saldo contara, el mismo dinero se contaría dos veces (recarga y uso). | 005, 010 | Confirmada (2026-12-28) |
| 2. Regla de unión alumno-club (001, criterio 10) | El alumno se une **con un código del club** (el admin lo comparte o lo cambia) o porque el admin lo registra. No hay búsqueda abierta de clubes para unirse. Supuesto, por verificar: hoy la app permite unirse sin código (comprobar en código). | Sin código, cualquiera entra a cualquier club y ve precios y datos; el código es fácil de explicar al club. | 001 (criterio 10), 002 | Propuesta, pendiente de confirmar por el dueño |
| 3. Hotfix de `/firebase/register` como tarea 0 de 002 | **Sí, aprobar como urgente**, en PR aparte (`fix/002-firebase-register`), antes de cualquier otra cosa. Se aprueba solo la tarea 0 sin esperar el resto de 002. Antes de desplegar: confirmar que la app envía token al registrar; y revisar en la base si ya existen usuarios `super_admin` o `tenant_admin` que nadie creó. | Hoy cualquiera puede crearse una cuenta super admin: es el hueco más grave y el arreglo es pequeño. | 002 (tarea 0), README de specs | Propuesta, pendiente de confirmar por el dueño |
| 4. 020: reservas vivas de un club suspendido y lectura del alumno | Las reservas futuras **se dejan vivas** (no se cancelan solas). Con el club suspendido: nadie reserva, paga ni recarga; el alumno **sí ve en solo lectura** sus reservas, saldo e historial, con etiqueta "club suspendido". El profesor ve su agenda en lectura. La cancelación y devolución de un caso concreto la hace el dueño a mano. Aviso por correo al admin si 006 ya existe; si no, el dueño avisa por WhatsApp. | Cancelar solo implica mover dinero sin que el club lo pida; dejar vivas es reversible y no inventa deudas. | 020 (preguntas 1 a 4), 012, 004 | Confirmada (2026-12-28) |
| 5. 021: privacidad y borrado de cuenta | Pagos: **se conservan** pero sin datos personales (anonimizar nombre y correo); plazo exacto lo valida un contador (estimación: varios años, supuesto, por verificar). Reservas futuras: **no se puede borrar la cuenta** hasta que terminen o el club las cancele. Saldo a favor: **bloquea el borrado** hasta que sea 0 (el club devuelve por fuera y el admin lo ajusta). Borrado con **gracia de 14 días** reversible y luego anonimizar. Profesor: se desactiva y se avisa al club; sus clases pasadas quedan anonimizadas. Mensajes: se anonimizan. Exportación: descarga directa. **Prioridad:** pospuesta mientras sea solo web y piloto; pasa a **obligatoria antes de publicar en tiendas** (Apple y Google exigen borrar la cuenta desde la app; verificar reglas vigentes antes de enviar). | Borrar pagos rompe la contabilidad del club; borrar sin gracia no se puede deshacer. | 021, 004, 005, 020 | Confirmada (2026-12-28) |
| 6. 006: correo y recordatorios sin depender de que Render duerma | Correo: **Brevo** (plan gratis con cupo diario, estimación de unos 300 correos al día, por verificar) o Resend como alternativa; ambos piden verificar un dominio. Recordatorios: un endpoint protegido con un secreto, que un **cron externo gratuito** (cron-job.org) llama cada 10 minutos; el endpoint busca recordatorios pendientes y los marca como enviados para no repetir. Esas llamadas además mantienen despierto a Render. Costo estimado: 0 USD/mes al inicio; si no basta, el plan pago de Render de nivel básico ronda 7 USD/mes (estimación, por verificar). Push y opción de apagar recordatorios: después. | Cero costo para el piloto y no se pierde ningún aviso si el servicio duerme. | 006 | Propuesta, pendiente de confirmar por el dueño |
| 7. Wompi: clubes sin clave al exigir firma | Migración en 4 pasos: (a) consulta de solo lectura para contar clubes con Wompi activo y sin `eventsKey`; (b) pedirles la clave y ponerla a mano; (c) desplegar el rechazo de avisos sin firma; (d) los que sigan sin clave quedan en "cobro online pendiente de configurar" y usan pago manual. Pagos online que queden a medias se concilian a mano consultando a Wompi. Supuesto, por verificar: en producción hay 0 o 1 clubes con cobros reales, así que el impacto es mínimo. | Rechazar sin avisar deja a un club con pagos aprobados que no se acreditan; es el peor caso de confianza. | 001 (criterios 1 y 2), 008 | Propuesta, pendiente de confirmar por el dueño |
| 8a. 012 precio, prueba, cobro y vencimiento | **Posponer** hasta tener 3 clubes pagando. Respuestas por defecto para cuando se active: precio fijo por club (cifra la define el dueño tras 5 conversaciones), prueba de 30 días, cobro manual por transferencia, 7 días de gracia y luego bloquear reservas nuevas (con la guardia de 020), nunca borrar datos. | Con 1 a 3 clubes basta una hoja de cálculo. | 012 | Confirmada (2026-12-28) |
| 8b. 014 deporte por club o por cancha | **Por cancha y por clase** (ya decidido en 3). Construcción: **posponer** hasta hablar con 5 clubes (2 de pádel). | Un club mixto rompería un dato por club; pero no se construye sin demanda. | 014, 016, 003 | Confirmada (2026-12-28) |
| 8c. 016 reparto de pago | **Posponer.** Respuesta por defecto: cada jugador paga su parte al aceptar, la cancha se confirma al llegar al mínimo de jugadores, y si no llega en el plazo se devuelve a saldo. Supuesto, por verificar con clubes de pádel. | Es L, depende de 004, 005 y 014, y hoy no hay un club de pádel que lo pida. | 016 | Confirmada (2026-12-28) |
| 9. Nombre de rama | Una sola regla: `feature/NNN-slug` (o `fix/NNN-slug` para hotfix), como dice `docs/specs/README.md`. Se corrige la línea "Rama:" de `tasks.md` donde difiere (001, 002, 003, 004, 005, 006, 020, 021). | Evita ramas duplicadas y agentes que no encuentran la rama. | 001, 002, 003, 004, 005, 006, 020, 021 | Propuesta, pendiente de confirmar por el dueño |

## Cambios de specs

- **001**: modificar: criterio 10 con la regla de código del club; migración Wompi en 4 pasos (criterios 1 y 2); cerrar las 3 preguntas abiertas; rama `feature/001-seguridad-permisos`.
- **002**: modificar: tarea 0 aprobable sola, urgente, rama `fix/002-firebase-register`, con revisión previa de usuarios admin existentes; rama del resto `feature/002-acceso-y-registro`.
- **003**: modificar: rama `feature/003-limpieza-pantallas`.
- **004**: modificar: rama `feature/004-cancelacion-y-reembolsos`.
- **005**: modificar: fijar la fórmula como decidida (wallet no es ingreso), añadir "saldo a favor de alumnos" y que devolver a saldo no baja lo cobrado; rama `feature/005-trazabilidad-de-dinero`.
- **006**: modificar: proveedor de correo (Brevo o Resend), cron externo con endpoint protegido y recordatorios idempotentes, costo estimado; rama `feature/006-avisos-y-recordatorios`.
- **007**: ninguno.
- **008**: modificar: nota de la migración de clave Wompi (paso d, "pendiente de configurar").
- **009**: ninguno.
- **010**: modificar: cerrar la fórmula (consume 005, incluye "saldo a favor" aparte).
- **011**: ninguno.
- **012**: modificar: anotar las respuestas por defecto de la pregunta 1 a 4 y que sigue pospuesta hasta 3 clubes pagando.
- **013**: ninguno.
- **014**: modificar: anotar "deporte por cancha y clase" y que no se construye hasta validar con clubes.
- **015**: ninguno.
- **016**: modificar: anotar la respuesta por defecto de reparto y que sigue pospuesta.
- **017, 018, 019**: ninguno.
- **020**: modificar: cerrar preguntas 1 a 4 (reservas vivas, lectura del alumno y profesor, etiqueta, aviso); rama `feature/020-suspension-de-club`.
- **021**: modificar: cerrar preguntas 1 a 7 con lo decidido, nueva prioridad "obligatoria antes de tiendas"; rama `feature/021-privacidad-y-datos`.
- **README de specs**: modificar: nota de que la tarea 0 de 002 se aprueba y despliega aparte.
- **Crear**: ninguno.

## Decisiones del PO (2026-12-28)

El dueño delegó las respuestas al agente `product-owner`; sus recomendaciones se adoptan como decisión confirmada.

| Spec | Decisión | Estado | Quién decide |
|---|---|---|---|
| 009 | Confirma el rival; 48 h → club valida. No recálculo histórico. Ranking oculto en piloto. | Confirmada (2026-12-28) | PO |
| 010 | v1 solo resumen del día; CSV; fórmula `MoneyReportService`; zona America/Bogota. | Confirmada (2026-12-28) | PO |
| 012 | Pospuesta hasta 3 clubes pagando. Precio fijo, 30 días prueba, cobro manual, 7 días gracia, nunca borrar. | Confirmada (2026-12-28) | PO |
| 013 | Dueño crea club con datos mínimos; admin completa con asistente guiado. | Confirmada (2026-12-28) | PO |
| 014 | Deporte por cancha y clase; precio por tipo; pospuesta hasta 5 clubes (2 pádel). | Confirmada (2026-12-28) | PO |
| 015 | Cobro por fecha; máx 12 semanas; configurable por club con topes globales. Después de 004 y 006. | Confirmada (2026-12-28) | PO |
| 016 | Cada jugador paga al aceptar; mínimo para confirmar; pospuesta hasta clubes de pádel. | Confirmada (2026-12-28) | PO |
| 017 | Cancelación automática si no hay mínimo; precio fijo dividido entre asistentes; después de 015. | Confirmada (2026-12-28) | PO |
| 018 | Recepción sin devolución de dinero; solo ve alumnos de sus clases; pospuesta (club piloto no la necesita). | Confirmada (2026-12-28) | PO |
| 019 | Retención según 021; profesor ve solo promedio; reprogramar admin ya existe, falta flujo estudiante. | Confirmada (2026-12-28) | PO |
| 020 | Reservas vivas; alumno con etiqueta "club suspendido" en solo lectura; profesor agenda en lectura; aviso al admin. | Confirmada (2026-12-28) | PO |
| 021 | Pagos anonimizados; bloquear borrado con reservas/saldo; gracia 14 días; exportación directa; mensajes anonimizados. | Confirmada (2026-12-28) | PO |

**Estado de specs:**
- Approved (listas para implementar): 009, 010, 013, 015, 017, 019, 020, 021.
- Draft pospuestas (decisiones registradas): 012, 014, 016, 018.
