# Diseño 003

Status: Approved

## Capas
Solo Flutter. Quitar o condicionar los widgets listados en requirements. Un helper de mensajes de error amigable en `core/` (reutilizar si ya existe antes de crear). Sin cambios de backend ni de API ni de datos.

## Seguridad
Sin impacto. Cuidar no filtrar mensajes técnicos del servidor en pantalla.

## Pruebas
Widget tests: los botones ya no aparecen; helper de errores convierte errores comunes (red, 401, 403, 500) a texto simple. `flutter analyze` y `dart format` limpios.
