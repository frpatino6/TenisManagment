# Handoff: priorización del informe de producto (19 specs, 5 olas)

Fecha: 2026-12-10. De: CEO. Para: architect y product-owner.
Base: `docs/product-review/INFORME.md`. Las afirmaciones sobre el código vienen del informe y están "por verificar".

**Veredicto:** reframe. El plan de 5 olas es un plan de ingeniería, no de negocio. Tiene 19 specs y ningún club pagando. Hay que fijar un objetivo distinto: UN club real usando el producto y pagando en unas 4 a 5 semanas, no "olas completas". Solo entra lo que bloquea eso.

## Huecos y supuestos débiles

- El plan no menciona vender. El informe dice "2 o 3 semanas arreglan olas 1 y 2", pero las olas 1 a 3 suman unas 10 specs, varias L. Es una estimación optimista y sin respaldo.
- Se asume que el club quiere "producto completo". Un club piloto quiere: cobrar, ver menos canchas vacías, menos WhatsApp. No quiere ranking, reportes ni recepción.
- No hay números: precio por club, costo de hosting, meta de clubes, runway. No se puede decidir planes (012) ni cuánto invertir sin eso.
- Ninguna spec incluye hablar con clubes. Sin 3 a 5 conversaciones reales no sabemos si cancelación, pádel o recurrentes pesan más.
- La ola 4 (panel del dueño, planes, alta guiada) se construye antes de tener un cliente. Es construir cobranza de suscripción sin saber si alguien pagará.
- Al ser multi-tenant, un piloto con 1 club permite operar manualmente lo que el panel automatizaría.

## Contraargumento más fuerte

Un fundador técnico diría: "Si vendo un producto con huecos de dinero, pierdo la confianza del primer club para siempre; mejor terminar las olas 1 a 3 enteras". Es válido para dinero y permisos, y por eso esos van primero. Pero no justifica construir canchas L, torneos y reportes antes de tener al primer club: el club piloto dirá qué le duele, y puede ser distinto de lo que supone el informe.

## Decisión recomendada

**Fase A: bloqueantes para un piloto con dinero real (objetivo 3 a 4 semanas, en este orden)**
1. 001 seguridad y permisos (firma Wompi, dueño del horario, roles de torneos, super admin). Entra completo. Es S y es lo que impide cobrar con tranquilidad.
2. 002 acceso y registro. Entra solo: bienvenida al admin del club nuevo, rol en registro Google. Sin esto no se puede ni dar de alta al piloto.
3. 004 cancelación y reembolsos, en versión mínima: ver decisión 1. Es el hueco que más duele al estudiante y al club.
4. 005 trazabilidad de dinero, versión mínima: historial de saldos, cobro manual con método y nota, ganancias solo cobradas. Es "confianza en los números" para el dueño del club.
5. 006 avisos: solo lo mínimo (cancelación y recordatorio 24 h). Si el costo es alto, correo primero y push después.
6. 008 cobros online autoservicio: solo si el piloto lo exige. Para el primer club, el equipo técnico puede configurar Wompi a mano. Posponer.
7. De 007 gestión de canchas: solo "no borrar cancha con reservas" y "bloquear cancha" y "reservar desde admin". Sin calendario por columnas todavía.

**Recortar o posponer hasta tener club pagando:**
- 003: solo ocultar botones rotos (rápido). Nada de terminar pantallas.
- 009 ranking: posponer. Excepción barata: dejar el ranking sin impacto visible hasta que exista confirmación, o ocultarlo en el piloto. No es lo que compra el club.
- 010 reportes: posponer. Un resumen del día simple solo si el piloto lo pide.
- 011 panel del dueño, 012 planes, 013 alta guiada: posponer. Con 1 a 3 clubes se gestiona a mano (hoja de cálculo y cobro por transferencia). Se construye al pasar de 3 clubes o cuando el trabajo manual duela.
- 014 multideporte: ver decisión 3. Solo textos neutros baratos antes; el resto después de validar pádel con conversaciones.
- Ola 5 completa (015 a 019): no tocar. Se decide por lo que pidan los clubes pagando. Excepción a vigilar: recurrentes (015) es probable que sea lo primero que pida un club de pádel o academia.

**Mínimo para el primer club pagando:** 001, 002, versión mínima de 004 y 005, correo de cancelación (006 mínimo), bloqueo y no borrar canchas, y configurar Wompi a mano. Más: un acuerdo escrito simple con el club (precio piloto, qué cubre, política de datos) y soporte por WhatsApp. No hace falta nada de las olas 4 y 5.

## Decisiones del dueño: cuáles primero y con qué recomendación

Tomar ya (bloquean el diseño de lo que entra en Fase A):

1. **Cancelación/reembolso (decisión 1 y 2).** Recomendación: configurable por club, con una sola variable simple: horas de plazo (por defecto 24). Dentro del plazo: devolución completa al saldo del club (no a tarjeta). Fuera del plazo: sin devolución. Si cancela el profesor o el club: siempre devolución completa y sin multa al estudiante. Multa solo por no presentarse, registrada como pendiente, no cobrada automáticamente. Devolver al saldo, no al medio de pago, evita tocar Wompi y reduce riesgo legal. Es difícil de revertir con alumnos reales, así que fijarla ahora y por escrito.
2. **Prioridad de negocio (decisión 8).** Recomendación: seguridad y dinero primero (Fase A), pero con un club piloto ya identificado y comprometido desde la semana 1; no esperar a terminar para empezar a hablar con clubes. Vender a clubes sin cobrar dinero real (piloto gratis o con tarifa simbólica) mientras se cierra la Fase A solo si el piloto sabe que es prueba.
3. **Pagos sin Wompi (decisión 4).** Recomendación: exigir saldo suficiente para reservar. Permitir deuda abre un problema de cobranza que el club no puede gestionar con esta app. Excepción: el administrador puede registrar un pago manual (efectivo) con método y nota.
4. **Registro de profesores (decisión 9).** Recomendación: solo por invitación del club, como hoy. Es lo más seguro y ya existe. Abrirlo después si un club lo pide.

Tomar después de tener un club (se resuelven con datos reales):

5. **Multideporte (decisión 3).** Recomendación provisional: el deporte es dato de la cancha y la clase, no solo del club (ya existe distinción de cancha). Pero NO construir 014 ahora. Primero 5 conversaciones con clubes de pádel (ver más abajo). Si no hay club de pádel interesado, no se invierte. Solo hacer ya los textos neutros de la landing y la app si cuestan poco.
6. **Ranking (decisión 5).** Recomendación: confirma el rival, y si no responde en 48 h lo valida el club. Decidir cuando se retome 009.
7. **Planes y cobro a clubes (decisión 6).** Recomendación: antes del panel, cobrar el piloto a mano (transferencia mensual), con precio fijo por club. Decidir plan y corte cuando haya 3 clubes. Desactivar por falta de pago debe ser suave: solo bloquear reservas nuevas, no borrar datos.
8. **Roles nuevos (decisión 7).** Recomendación: por ahora un solo administrador por club (o dos si es trivial). Recepción es 018, después.

## Trade-offs

- Sin panel del dueño ni planes, el cobro a clubes y la gestión de tenants son manuales. Aceptable hasta unos 3 clubes; después se vuelve cuello de botella.
- Sin ranking confiable, se pierde un diferenciador de torneos. Se ofrece el piloto sin él.
- Pádel se retrasa. Si el primer club es de pádel, esta lista cambia (ver métrica).
- Versiones mínimas de 004 y 005 dejan deuda técnica; hay que poder ampliarlas sin rehacer.

## Métrica que demostraría que me equivoco

- Si en 2 semanas de conversaciones con 5 clubes, 3 o más dicen que no firmarían sin pádel real, reservas recurrentes o calendario por cancha, subir esas specs antes de 004/005.
- Si el club piloto, tras 30 días, hace menos del 50% de sus reservas por la app (el resto sigue por WhatsApp), el problema es de adopción/distribución y no de funcionalidades.
- Si la Fase A pasa de 5 semanas, el recorte no fue suficiente.

## Siguiente paso (esta semana)

El dueño agenda 5 conversaciones con clubes o academias (idealmente 2 de pádel) y confirma UN piloto con fecha. En paralelo: decidir cancelación (decisión 1 y 2 arriba), y el product-owner escribe 001 y 002.

## Pedidos al architect y product-owner

Para cada ítem: qué, por qué, prioridad, y señal de que no hace falta.

- **001 seguridad y permisos** (must-have antes del primer club). Evita pagos falsos y que un profesor borre agenda ajena. Señal de que sobra: ninguna, solo verificar qué ya está cubierto.
- **002 acceso y registro** (must-have). Sin esto no se puede dar de alta al club piloto. Señal: si el piloto se activa a mano sin riesgo, bajar a "pronto".
- **004 cancelación y reembolsos, versión mínima** (must-have). Reglas de la decisión 1. Sin cancelación el estudiante llama al club y el club pierde la confianza. Señal: si el piloto acepta cancelar solo por administrador, bajar a "pronto".
- **005 trazabilidad de dinero, versión mínima** (must-have). El dueño del club debe confiar en sus cifras. Señal: nada, es requisito de venta.
- **006 avisos, mínimo** (must-have solo cancelación y recordatorio 24 h). Reduce canchas vacías y no-shows. Señal: si el club ya recuerda por WhatsApp, posponer.
- **007 parcial**: no borrar canchas con reservas, bloquear canchas, reservar desde admin (must-have para operar sin WhatsApp). Calendario por columnas: después.
- **003**: solo ocultar botones que no funcionan (rápido, must-have para no dar mala imagen).
- **008, 009, 010, 011, 012, 013, 014, 015 a 019**: posponer. Revisar en una sesión con el CEO cuando haya un club pagando o 5 conversaciones hechas.

**Restricciones:**
- Presupuesto de tokens limitado: tareas pequeñas, una spec a la vez, tests solo de lo tocado, una corrida completa al final.
- No construir: planes, panel del dueño, recepción, lista de espera, clases grupales, pádel con pago dividido.
- No prometer al club por escrito reembolsos a tarjeta ni plazos distintos a la decisión 1 hasta que el dueño la apruebe.
- Cualquier cambio de política de cancelación y de datos se discute antes; es difícil de revertir.

**Por verificar (código):**
- Que la firma de Wompi hoy se acepta sin firma (informe punto 1).
- Que el servidor evita doble reserva simultánea (si no, es must-have antes del piloto).
- Qué camino de registro usa producción.
- Si el cobro online ya se puede configurar fuera de la pantalla del admin.
- Qué pasa con datos al desactivar un club.
