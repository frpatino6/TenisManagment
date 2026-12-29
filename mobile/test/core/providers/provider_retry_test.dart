import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/core/providers/provider_retry.dart';
import 'package:tennis_management/core/providers/tenant_suspension_provider.dart';
import 'package:tennis_management/core/services/http_client.dart';

void main() {
  group('appProviderRetry', () {
    test('returns null for TenantSuspendedException', () {
      expect(appProviderRetry(0, TenantSuspendedException.suspended()), isNull);
    });

    test('keeps the default backoff for other errors', () {
      expect(
        appProviderRetry(0, Exception('temporary failure')),
        equals(const Duration(milliseconds: 200)),
      );
    });
  });

  test('FutureProvider does not retry TENANT_SUSPENDED requests', () async {
    var calls = 0;
    final mockClient = MockClient((request) async {
      calls++;
      return http.Response(
        jsonEncode({
          'success': false,
          'message': 'Este club está suspendido temporalmente',
          'code': 'TENANT_SUSPENDED',
        }),
        403,
        headers: {'content-type': 'application/json'},
      );
    });
    final container = ProviderContainer(
      retry: appProviderRetry,
      overrides: [
        appHttpClientProvider.overrideWith(
          (ref) => AppHttpClient(ref, client: mockClient),
        ),
      ],
    );
    addTearDown(container.dispose);
    final provider = FutureProvider<String>((ref) async {
      final response = await ref
          .read(appHttpClientProvider)
          .get(Uri.parse('https://example.com/api/analytics/overview'));
      return response.body;
    });
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    await Future<void>.delayed(const Duration(milliseconds: 500));

    expect(calls, equals(1));
    final state = subscription.read();
    expect(state, isA<AsyncError<String>>());
    expect(
      (state as AsyncError<String>).error,
      isA<TenantSuspendedException>(),
    );
    expect(
      container.read(tenantSuspendedProvider),
      equals('Este club está suspendido temporalmente'),
    );
  });
}
