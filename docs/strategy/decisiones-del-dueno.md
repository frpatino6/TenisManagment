# Decisiones del dueño (sección 6 del informe de producto)

Fecha: 2026-12-10. Autor: CEO (con criterio de product-owner). Estado de todas: **Propuesta, pendiente de confirmar por el dueño**.
Regla: lo difícil de revertir (política de cancelación, dinero, datos) se confirma por escrito antes de prometerlo a un club. Ninguna cifra de precio aquí es dato de mercado; son estimaciones a validar con clubes.

| # | Decisión | Respuesta | Por qué | Specs afectadas | Estado |
|---|---|---|---|---|---|
| 1 | Política de cancelación | Configurable por club con una sola variable: horas de plazo. Por defecto 24 h, mínimo 2 h, máximo 72 h. Dentro del plazo: devolución completa al **saldo del club** (no a tarjeta), también si se pagó en efectivo o transferencia. Fuera del plazo: sin devolución. La multa por no presentarse queda **fuera** de la primera versión. | Una variable es fácil de explicar al club. Devolver al saldo no toca Wompi y reduce riesgo legal. Sin multa en v1 evita disputas con alumnos reales. | 004 (preguntas 1 a 4), 005, 006, 015 | Propuesta, pendiente de confirmar por el dueño |
| 2 | Quién cancela y quién paga la multa | Si cancela el profesor o el club: siempre devolución completa y nunca multa al estudiante. El profesor no puede multar. La multa (cuando exista, después del piloto) solo por no presentarse, la marca el administrador, queda como deuda pendiente y no se cobra sola. | Hoy el profesor puede multar aunque cancele él: es injusto y es el primer reclamo que llegaría al club. | 004, 005, 001 (permisos del profesor), 018 (recepción) | Propuesta, pendiente de confirmar por el dueño |
| 3 | Multideporte | El deporte es dato de la **cancha y la clase**, no solo del club. Precio por tipo de cancha. Antes del piloto solo textos neutros (sin "tenis" fijo). 014 no se construye hasta hablar con 5 clubes, idealmente 2 de pádel. | Un club puede tener canchas de tenis y de pádel; dato por club se rompería. Pero invertir sin ver interés de clubes de pádel es apostar. | 014, 016, 003 (textos neutros), 013 | Propuesta, pendiente de confirmar por el dueño |
| 4 | Pagos sin Wompi | Se exige saldo suficiente para reservar. Sin deuda. Excepción: el administrador registra un pago manual (efectivo o transferencia) con método y nota, que acredita saldo o marca la reserva como pagada. | El club no tiene cómo cobrar deudas desde la app. Saldo siempre >= 0 simplifica el historial de dinero. | 005 (pregunta 1), 007 (reserva desde admin: cobra al saldo o queda como cobro manual), 008 | Propuesta, pendiente de confirmar por el dueño |
| 5 | Ranking: quién confirma | Confirma el rival. Si no responde en 48 h, valida el club. No se recalcula el ranking histórico. Para el piloto: **ocultar el ranking** con una bandera por club. | El rival es quien tiene incentivo a corregir; el club es el respaldo. El ranking no es lo que compra el primer club. | 009, 003 (ocultar), 001 (roles de torneos) | Propuesta, pendiente de confirmar por el dueño |
| 6 | Planes y cobro a clubes | Piloto: cobro manual por transferencia mensual, un precio fijo por club (no por cancha), sin planes. El precio lo define el dueño tras 5 conversaciones con clubes. Planes y suscripción cuando haya 3 clubes pagando. Al no pagar: tras días de gracia, bloquear solo reservas nuevas; nunca borrar datos. Prueba de 30 días. | Con 1 a 3 clubes, una hoja de cálculo basta. Construir cobranza antes de tener un cliente es riesgo sin evidencia. | 012, 011, 013 | Propuesta, pendiente de confirmar por el dueño |
| 7 | Roles nuevos | Piloto: un administrador por club (se permite un segundo solo si ya es trivial en el código). Recepción no se construye. | Ningún club ha pedido recepción todavía. Es L y exige decidir permisos de dinero. | 018, 004 (pregunta de recepción), 002 | Propuesta, pendiente de confirmar por el dueño |
| 8 | Prioridad de negocio | Primero seguridad y dinero (001, 002, 004 y 005 mínimos, 006 mínimo, parte de 007), pero **vender en paralelo**: un club piloto con fecha desde la semana 1, avisado de que es prueba. Meta: un club usando y pagando en 4 a 5 semanas. | Terminar todo antes de vender retrasa lo que más importa: saber si alguien paga. Vender con huecos de dinero destruye la confianza: por eso esos van primero. | Todas; fija el orden 001, 002, 004, 005, 006, 007 parcial, 003 mínimo | Propuesta, pendiente de confirmar por el dueño |
| 9 | Registro público de profesores | Solo por invitación del club, como hoy. Mensaje claro "pendiente de invitación" al que se registre solo. Abrirlo con aprobación del admin solo si un club lo pide. | Es lo más seguro y ya existe. Abrirlo trae spam y datos de gente sin vínculo con un club. | 002 (pregunta 1), 001 | Propuesta, pendiente de confirmar por el dueño |

## Acciones del dueño que no son de código (por verificar / hacer)

- Elegir proveedor de correo y poner credenciales en Render (006). Decidir si se paga plan de Render siempre activo o se usa un cron externo (006, pregunta 4).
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
