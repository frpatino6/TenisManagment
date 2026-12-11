/// Contraseña de los usuarios de prueba, inyectada con
/// `--dart-define=TEST_USER_PASSWORD=...` al ejecutar los tests de integración.
const String testUserPassword = String.fromEnvironment('TEST_USER_PASSWORD');
