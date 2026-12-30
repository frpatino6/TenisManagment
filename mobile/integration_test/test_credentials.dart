/// Contraseña de los usuarios de prueba, inyectada con
/// `--dart-define-from-file=.env.test` (archivo local en `mobile/`, fuera de git)
/// al ejecutar los tests de integración.
const String testUserPassword = String.fromEnvironment('TEST_USER_PASSWORD');
