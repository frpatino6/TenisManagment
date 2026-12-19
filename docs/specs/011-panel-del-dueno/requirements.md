# 011 Panel del dueño: requirements

Status: Approved
Ola: 4. Prioridad: Alta. Esfuerzo: L. Depende de: 001 (super admin con pantalla propia), 005 (cifras cobrado/pendiente).

## Problema
El super administrador no tiene pantalla en la app. Ya existen en el servidor `/admin/tenants` (crear, listar, editar, activar, desactivar) y `/admin/metrics` (`backend/src/presentation/routes/admin.ts:26-34`), pero los prospectos de la landing (`LeadModel`, creados en `public.ts:10`) no se pueden consultar y no hay auditoría.

## Objetivos
- Ver y gestionar clubes sin ayuda técnica.
- Ver y dar seguimiento a prospectos de la landing.
- Ver métricas con cobrado y pendiente separados.
- Dejar rastro de cada acción del dueño.

## Fuera de alcance
Cobro de suscripción (012), alta guiada (013), marketing, edición de datos internos del club, roles nuevos.

## Criterios de aceptación
- WHEN un usuario super administrador abre la app THE SYSTEM SHALL mostrar el panel del dueño y no las pantallas de alumno.
- WHEN un usuario que no es super administrador llama a una ruta del panel THE SYSTEM SHALL responder 403.
- WHEN el dueño abre la lista de clubes THE SYSTEM SHALL mostrar nombre, estado (activo/inactivo) y fecha de alta, con búsqueda por nombre.
- WHEN el dueño desactiva o activa un club THE SYSTEM SHALL pedir confirmación, aplicar el cambio y registrar la acción en la auditoría.
- WHEN el dueño abre prospectos THE SYSTEM SHALL listar los de la landing con estado nuevo, contactado o descartado y permitir cambiar el estado.
- WHEN el dueño ve métricas THE SYSTEM SHALL mostrar por separado lo cobrado y lo pendiente, y nunca sumarlos.
- WHEN el dueño ve el detalle de un club THE SYSTEM SHALL mostrar solo cifras agregadas, sin datos personales de alumnos.
- WHEN se registra una acción del dueño THE SYSTEM SHALL guardar quién, cuándo, qué y sobre qué club, sin poder editarse ni borrarse desde la app.
- WHEN no hay clubes o prospectos THE SYSTEM SHALL mostrar un estado vacío con texto claro.

## Preguntas abiertas
- Versión mínima: ¿el dueño puede crear un club desde el panel o se deja a 013?
- Qué hace desactivar un club con alumnos y reservas (por verificar; recomendación del CEO: solo bloquear reservas nuevas, no borrar datos).
