import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/core/utils/friendly_error_message.dart';

void main() {
  group('FriendlyErrorMessage.from', () {
    test('should explain a missing connection in simple words', () {
      final message = FriendlyErrorMessage.from(
        NetworkException.noConnection(),
      );

      expect(message, 'Revisa tu conexión a internet e inténtalo de nuevo.');
    });

    test('should explain a socket failure as missing connection', () {
      final message = FriendlyErrorMessage.from(
        Exception('SocketException: Failed host lookup'),
      );

      expect(message, 'Revisa tu conexión a internet e inténtalo de nuevo.');
    });

    test('should explain a timeout as missing connection', () {
      final message = FriendlyErrorMessage.from(NetworkException.timeout());

      expect(message, 'Revisa tu conexión a internet e inténtalo de nuevo.');
    });

    test('should ask the user to sign in again on 401', () {
      final message = FriendlyErrorMessage.from(
        NetworkException.serverError(statusCode: 401),
      );

      expect(message, 'Tu sesión expiró. Inicia sesión de nuevo.');
    });

    test('should ask the user to sign in again on expired token', () {
      final message = FriendlyErrorMessage.from(AuthException.tokenExpired());

      expect(message, 'Tu sesión expiró. Inicia sesión de nuevo.');
    });

    test('should explain a 403 as missing permission', () {
      final message = FriendlyErrorMessage.from(
        NetworkException.serverError(statusCode: 403),
      );

      expect(message, 'No tienes permiso para hacer esta acción.');
    });

    test('should explain a 500 as a server problem', () {
      final message = FriendlyErrorMessage.from(
        NetworkException.serverError(statusCode: 500),
      );

      expect(
        message,
        'El servidor tiene problemas en este momento. Inténtalo más tarde.',
      );
    });

    test('should show the message of a validation error', () {
      final message = FriendlyErrorMessage.from(
        ValidationException('El nombre es obligatorio'),
      );

      expect(message, 'El nombre es obligatorio');
    });

    test('should show the message of a domain error', () {
      final message = FriendlyErrorMessage.from(
        DomainException('No hay cupos disponibles'),
      );

      expect(message, 'No hay cupos disponibles');
    });

    test('should show the suspended club message', () {
      final message = FriendlyErrorMessage.from(
        TenantSuspendedException.suspended(),
      );

      expect(message, 'Este club está suspendido temporalmente');
    });

    test('should explain a 404 as not found', () {
      final message = FriendlyErrorMessage.from(
        NetworkException.serverError(statusCode: 404),
      );

      expect(message, 'No encontramos lo que buscabas.');
    });

    test('should use a generic message for unknown errors without codes', () {
      final message = FriendlyErrorMessage.from(Exception('boom: null check'));

      expect(message, 'Algo salió mal. Inténtalo de nuevo.');
    });

    test('should accept null without failing', () {
      expect(
        FriendlyErrorMessage.from(null),
        'Algo salió mal. Inténtalo de nuevo.',
      );
    });

    test('should not expose technical details or status codes', () {
      final messages = [
        FriendlyErrorMessage.from(
          NetworkException.serverError(statusCode: 500),
        ),
        FriendlyErrorMessage.from(
          NetworkException.serverError(statusCode: 404),
        ),
        FriendlyErrorMessage.from(Exception('Instance of Foo')),
      ];

      for (final message in messages) {
        expect(message, isNot(contains('SERVER_ERROR')));
        expect(message, isNot(contains('Exception')));
        expect(message, isNot(matches(RegExp(r'\d{3}'))));
      }
    });
  });
}
