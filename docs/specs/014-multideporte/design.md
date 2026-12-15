# 014 Multideporte: design

Status: Draft (Propuesta)

## Capas
- Datos: `TenantConfig.basePricing` suma `courtRentalByType { tennis?, padel? }` (opcional, con respaldo al `courtRental` actual). Especialidades de `ProfessorModel.specialties` (`string[]`) pasan a validarse contra un catálogo por deporte. Si el deporte se vuelve dato de la clase (según decisión), campo `sport` en Service/Schedule con valor por defecto 'tennis' para datos existentes.
- Aplicación: resolver de precio único (función pura) usado por reservas y pagos; no duplicar lógica en controladores.
- Flutter/landing: centralizar textos en un archivo de cadenas por deporte; reemplazar menciones fijas a tenis.

## Seguridad
Sin superficie nueva de permisos; validar con Zod que el tipo de cancha y deporte estén en el catálogo.

## Pruebas
Resolver de precio (con y sin precio por tipo), compatibilidad con clubes existentes, textos por deporte.
