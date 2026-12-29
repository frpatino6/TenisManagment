import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/constants/error_messages.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';

void main() {
  group('TenantSuspendedException', () {
    test('suspended uses default message and code', () {
      final exception = TenantSuspendedException.suspended();

      expect(exception, isA<DomainException>());
      expect(exception.message, equals(ErrorMessages.tenantSuspended));
      expect(exception.code, equals(TenantSuspendedException.errorCode));
    });

    test('suspended keeps backend message', () {
      final exception = TenantSuspendedException.suspended(
        message: 'Mensaje del club',
      );

      expect(exception.message, equals('Mensaje del club'));
      expect(exception.code, equals('TENANT_SUSPENDED'));
    });

    group('tryFromResponseBody', () {
      test('returns exception for TENANT_SUSPENDED body', () {
        final body = jsonEncode({
          'success': false,
          'message': 'Este club está suspendido temporalmente',
          'code': 'TENANT_SUSPENDED',
        });

        final exception = TenantSuspendedException.tryFromResponseBody(body);

        expect(exception, isA<TenantSuspendedException>());
        expect(
          exception?.message,
          equals('Este club está suspendido temporalmente'),
        );
      });

      test('uses default message when body has no message', () {
        final body = jsonEncode({'success': false, 'code': 'TENANT_SUSPENDED'});

        final exception = TenantSuspendedException.tryFromResponseBody(body);

        expect(exception?.message, equals(ErrorMessages.tenantSuspended));
      });

      test('returns null for another error code', () {
        final body = jsonEncode({
          'success': false,
          'message': 'Forbidden',
          'code': 'FORBIDDEN',
        });

        expect(TenantSuspendedException.tryFromResponseBody(body), isNull);
      });

      test('returns null for invalid or empty bodies', () {
        expect(TenantSuspendedException.tryFromResponseBody(''), isNull);
        expect(
          TenantSuspendedException.tryFromResponseBody('not-json'),
          isNull,
        );
        expect(TenantSuspendedException.tryFromResponseBody('[]'), isNull);
      });
    });

    group('isTenantSuspended', () {
      test('detects the typed exception', () {
        expect(
          TenantSuspendedException.isTenantSuspended(
            TenantSuspendedException.suspended(),
          ),
          isTrue,
        );
      });

      test('detects another app exception with the code', () {
        expect(
          TenantSuspendedException.isTenantSuspended(
            DomainException('Suspendido', code: 'TENANT_SUSPENDED'),
          ),
          isTrue,
        );
      });

      test('returns false for other errors', () {
        expect(
          TenantSuspendedException.isTenantSuspended(
            DomainException('Otro', code: 'OTHER'),
          ),
          isFalse,
        );
        expect(
          TenantSuspendedException.isTenantSuspended(Exception('boom')),
          isFalse,
        );
        expect(TenantSuspendedException.isTenantSuspended(null), isFalse);
      });
    });
  });
}
