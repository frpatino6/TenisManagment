import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tennis_management/core/constants/error_messages.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/core/providers/tenant_suspension_provider.dart';
import 'package:tennis_management/core/services/http_client.dart';

ProviderContainer _createContainer(http.Client client) {
  return ProviderContainer(
    overrides: [
      appHttpClientProvider.overrideWith(
        (ref) => AppHttpClient(ref, client: client),
      ),
    ],
  );
}

http.Response _tenantSuspendedResponse({
  String message = 'Este club está suspendido temporalmente',
}) {
  return http.Response(
    jsonEncode({
      'success': false,
      'message': message,
      'code': 'TENANT_SUSPENDED',
    }),
    403,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  group('AppHttpClient TENANT_SUSPENDED handling', () {
    final requests =
        <String, Future<http.Response> Function(AppHttpClient, Uri)>{
          'get': (client, uri) => client.get(uri),
          'post': (client, uri) => client.post(uri, body: '{}'),
          'put': (client, uri) => client.put(uri, body: '{}'),
          'patch': (client, uri) => client.patch(uri, body: '{}'),
          'delete': (client, uri) => client.delete(uri),
          'head': (client, uri) => client.head(uri),
        };

    for (final entry in requests.entries) {
      test('${entry.key} throws typed exception and notifies once', () async {
        var callCount = 0;
        final mockClient = MockClient((request) async {
          callCount++;
          return _tenantSuspendedResponse();
        });
        final container = _createContainer(mockClient);
        addTearDown(container.dispose);
        final client = container.read(appHttpClientProvider);

        await expectLater(
          entry.value(client, Uri.parse('https://example.com/api/action')),
          throwsA(
            isA<TenantSuspendedException>()
                .having(
                  (error) => error.code,
                  'code',
                  TenantSuspendedException.errorCode,
                )
                .having(
                  (error) => error.message,
                  'message',
                  'Este club está suspendido temporalmente',
                ),
          ),
        );

        expect(callCount, equals(1));
        expect(
          container.read(tenantSuspendedProvider),
          equals('Este club está suspendido temporalmente'),
        );
      });
    }

    test('uses the message sent by the backend', () async {
      final mockClient = MockClient(
        (request) async =>
            _tenantSuspendedResponse(message: 'Club pausado por el dueño'),
      );
      final container = _createContainer(mockClient);
      addTearDown(container.dispose);
      final client = container.read(appHttpClientProvider);

      await expectLater(
        client.get(Uri.parse('https://example.com/api/action')),
        throwsA(
          isA<TenantSuspendedException>().having(
            (error) => error.message,
            'message',
            'Club pausado por el dueño',
          ),
        ),
      );
      expect(
        container.read(tenantSuspendedProvider),
        equals('Club pausado por el dueño'),
      );
    });

    test('falls back to the default message without message field', () async {
      final mockClient = MockClient(
        (request) async => http.Response(
          jsonEncode({'success': false, 'code': 'TENANT_SUSPENDED'}),
          403,
        ),
      );
      final container = _createContainer(mockClient);
      addTearDown(container.dispose);
      final client = container.read(appHttpClientProvider);

      await expectLater(
        client.get(Uri.parse('https://example.com/api/action')),
        throwsA(
          isA<TenantSuspendedException>().having(
            (error) => error.message,
            'message',
            ErrorMessages.tenantSuspended,
          ),
        ),
      );
      expect(
        container.read(tenantSuspendedProvider),
        equals(ErrorMessages.tenantSuspended),
      );
    });

    test('returns other 403 responses without notifying', () async {
      var callCount = 0;
      final mockClient = MockClient((request) async {
        callCount++;
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Forbidden',
            'code': 'FORBIDDEN',
          }),
          403,
        );
      });
      final container = _createContainer(mockClient);
      addTearDown(container.dispose);
      final client = container.read(appHttpClientProvider);

      final response = await client.get(
        Uri.parse('https://example.com/api/action'),
      );

      expect(response.statusCode, equals(403));
      expect(callCount, equals(1));
      expect(container.read(tenantSuspendedProvider), isNull);
    });

    test('returns non-JSON 403 responses without notifying', () async {
      final mockClient = MockClient(
        (request) async => http.Response('Forbidden', 403),
      );
      final container = _createContainer(mockClient);
      addTearDown(container.dispose);
      final client = container.read(appHttpClientProvider);

      final response = await client.get(
        Uri.parse('https://example.com/api/action'),
      );

      expect(response.statusCode, equals(403));
      expect(container.read(tenantSuspendedProvider), isNull);
    });

    test('does not treat a non-403 status as suspension', () async {
      final mockClient = MockClient(
        (request) async => http.Response(
          jsonEncode({
            'success': false,
            'message': 'Este club está suspendido temporalmente',
            'code': 'TENANT_SUSPENDED',
          }),
          200,
        ),
      );
      final container = _createContainer(mockClient);
      addTearDown(container.dispose);
      final client = container.read(appHttpClientProvider);

      final response = await client.get(
        Uri.parse('https://example.com/api/action'),
      );

      expect(response.statusCode, equals(200));
      expect(container.read(tenantSuspendedProvider), isNull);
    });
  });
}
