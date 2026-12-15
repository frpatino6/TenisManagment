# 014 Multideporte: requirements

Status: Draft (PROPUESTA: decisión pendiente del dueño)
Ola: 4. Prioridad: Pospuesta (no se construye hasta hablar con 5 clubes, 2 de pádel; Ronda 2, 8b). Antes: Media. Esfuerzo: L. Depende de: 007 (canchas).

## Problema
El producto habla solo de tenis (landing, textos, especialidades) aunque la cancha ya distingue `tennis | padel | multi` (`backend/src/infrastructure/database/models/CourtModel.ts:14`). Los precios base son por tipo de servicio, no por tipo de cancha (`TenantModel.ts`, `basePricing`).

## Aviso del CEO
No construir hasta validar pádel con conversaciones con clubes. Solo textos neutros baratos se pueden adelantar.

## Pregunta abierta para el dueño
Respuesta propuesta (pendiente de confirmar por el dueño): el deporte es **por cancha y por clase**, y el club muestra la unión; no se construye hasta validar con clubes. Pregunta original: ¿El deporte es dato del club (tenis, pádel o ambos) o de cada cancha y clase? Recomendación provisional: de la cancha y la clase, con el club mostrando la unión. ¿Hay precios distintos por deporte? ¿Hay al menos un club de pádel interesado?

## Objetivos (propuesta)
Textos neutros, especialidades por deporte, precios por tipo de cancha y landing neutral.

## Fuera de alcance
Pago dividido, invitar jugadores, 4 jugadores por reserva (016), clases grupales (017).

## Criterios de aceptación
- WHEN un club solo tiene canchas de pádel THE SYSTEM SHALL mostrar textos de pádel y no mencionar tenis en la app.
- WHEN un club tiene canchas de varios deportes THE SYSTEM SHALL mostrar el deporte en cada cancha y permitir filtrar.
- WHEN el administrador define precios THE SYSTEM SHALL permitir un precio por tipo de cancha (tenis, pádel).
- WHEN un alumno reserva una cancha THE SYSTEM SHALL cobrar el precio del tipo de esa cancha.
- WHEN un precio por tipo de cancha no está definido THE SYSTEM SHALL usar el precio base actual (sin romper clubes existentes).
- WHEN un profesor elige especialidades THE SYSTEM SHALL ofrecer la lista según los deportes del club.
- WHEN un visitante abre la landing THE SYSTEM SHALL mostrar textos neutros de tenis y pádel.
- WHEN se crea una clase o una cancha THE SYSTEM SHALL guardar el deporte en la cancha y en la clase, no como dato único del club.
