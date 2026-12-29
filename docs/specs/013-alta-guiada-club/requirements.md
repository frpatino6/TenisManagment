# 013 Alta guiada de club: requirements

Status: Approved
Ola: 4. Prioridad: Alta. Esfuerzo: M. Depende de: 002 (bienvenida al administrador), 011.

## Problema
Crear un club es un solo paso técnico (`POST /admin/tenants`, `admin.ts:26`) y el administrador queda sin guía: la configuración (logo, horarios, canchas, precios, profesores) vive en pantallas separadas (`tenant.ts:31-45`). Un club nuevo no sabe por dónde empezar.

## Objetivos
Un asistente de pasos que deja un club listo para recibir reservas.

## Fuera de alcance
Importar datos de otros sistemas, cobros online (008), planes (012), marketing.

## Criterios de aceptación
- WHEN el dueño crea un club THE SYSTEM SHALL enviar al administrador el correo de bienvenida con enlace para crear contraseña (de 002).
- WHEN el administrador entra por primera vez THE SYSTEM SHALL mostrar el asistente con los pasos: datos del club y logo, horarios, canchas, precios, invitar profesores.
- WHEN el administrador completa un paso THE SYSTEM SHALL guardarlo de inmediato y marcarlo como hecho.
- WHEN el administrador cierra el asistente a medias THE SYSTEM SHALL permitir retomarlo desde el último paso pendiente.
- WHEN un paso es opcional (invitar profesores) THE SYSTEM SHALL permitir omitirlo.
- WHEN faltan canchas u horarios THE SYSTEM SHALL mostrar el club como "configuración incompleta" al dueño y SHALL impedir que los alumnos reserven.
- WHEN todos los pasos obligatorios están hechos THE SYSTEM SHALL marcar el club como listo.
- WHEN un dato es inválido (hora de cierre antes de apertura, precio negativo) THE SYSTEM SHALL mostrar el error en lenguaje simple.

## Decisiones del PO (2026-12-28)
- El dueño (super admin) crea el club con datos mínimos (nombre, ciudad y primer admin) y el administrador completa canchas, horarios y política de cancelación con el asistente guiado.
