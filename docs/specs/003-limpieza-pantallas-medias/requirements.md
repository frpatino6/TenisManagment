# 003 Limpieza de pantallas a medias

Status: Approved | Ola 1 | Esfuerzo: S | Origen: INFORME.md punto 16. Alcance recortado por el CEO: solo ocultar, no terminar.

## Problema
Botones que muestran "próximamente" o "en desarrollo" dan mala imagen. Ejemplos verificados:
- `mobile/lib/features/home/presentation/widgets/user_profile_card.dart:156` (edición de perfil)
- `features/auth/presentation/screens/login_screen.dart:233` (recuperar contraseña)
- `features/student/presentation/screens/my_bookings_screen.dart:762` (cancelar reserva; NO se oculta aquí, lo resuelve 004)
- `features/professor/presentation/screens/student_profile_screen.dart:216,231` (contactar, ver clases)
- `features/professor/presentation/screens/metric_detail_screen.dart:235,245,255` y `analytics_dashboard_screen.dart:272,291` (exportar, compartir)
- `features/home/presentation/widgets/favorite_professor_card.dart:286` (texto "Próximamente", por revisar)

## Objetivos
Que ningún botón visible diga "próximamente"; errores en lenguaje simple.

## Fuera de alcance
Terminar esas funciones; cancelación del estudiante (004).

## Criterios de aceptación
1. WHEN el usuario ve una pantalla, THE SYSTEM SHALL NOT mostrar botones que solo responden "próximamente" o "en desarrollo".
2. WHEN el botón de cancelar reserva del estudiante no tiene función real, THE SYSTEM SHALL mantenerlo oculto o deshabilitado con texto claro "Para cancelar, contacta al club" hasta que 004 lo implemente.
3. WHEN ocurre un error al usuario, THE SYSTEM SHALL mostrar un mensaje en lenguaje simple, sin códigos ni texto técnico.
4. THE SYSTEM SHALL NOT mostrar el ranking en el piloto.
5. WHEN el usuario pulsa "¿Olvidaste tu contraseña?", THE SYSTEM SHALL enviar el correo de recuperación de Firebase y confirmarlo en lenguaje simple.

## Decisiones del dueño
- Recuperar contraseña: se conecta a Firebase (`sendPasswordResetEmail`); no se oculta.
- Editar perfil, contactar alumno, ver clases, exportar y compartir: se ocultan; programarlos requeriría specs nuevas, solo si un club lo pide.
- Ranking: se oculta en el piloto.
