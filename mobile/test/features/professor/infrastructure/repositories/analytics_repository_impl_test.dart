import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/providers/tenant_suspension_provider.dart';
import 'package:tennis_management/core/services/http_client.dart';
import 'package:tennis_management/features/professor/infrastructure/repositories/analytics_repository_impl.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

void main() {
  late MockFirebaseAuth auth;
  late MockUser user;

  setUp(() {
    auth = MockFirebaseAuth();
    user = MockUser();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.getIdToken(true)).thenAnswer((_) async => 'id-token');
  });

  ({AnalyticsRepositoryImpl repository, ProviderContainer container})
  createRepository(http.Client client, {String? tenantId = 'tenant-1'}) {
    final container = ProviderContainer(
      overrides: [
        appHttpClientProvider.overrideWith(
          (ref) => AppHttpClient(ref, client: client),
        ),
      ],
    );
    addTearDown(container.dispose);
    if (tenantId != null) {
      container.read(currentTenantIdProvider.notifier).update(tenantId);
    }
    final repository = AnalyticsRepositoryImpl(
      firebaseAuth: auth,
      httpClient: container.read(appHttpClientProvider),
    );
    return (repository: repository, container: container);
  }

  group('AnalyticsRepositoryImpl', () {
    test('sends X-Tenant-ID header on analytics requests', () async {
      String? tenantHeader;
      String? authHeader;
      final mockClient = MockClient((request) async {
        tenantHeader = request.headers['X-Tenant-ID'];
        authHeader = request.headers['Authorization'];
        return http.Response(
          jsonEncode({
            'title': 'Ingresos',
            'type': 'bar',
            'data': <Map<String, dynamic>>[],
          }),
          200,
        );
      });
      final created = createRepository(mockClient);

      final result = await created.repository.getRevenueData();

      expect(result.title, equals('Ingresos'));
      expect(tenantHeader, equals('tenant-1'));
      expect(authHeader, equals('Bearer id-token'));
    });

    test('throws TenantSuspendedException on TENANT_SUSPENDED', () async {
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
        );
      });
      final created = createRepository(mockClient);

      await expectLater(
        created.repository.getOverview(),
        throwsA(isA<TenantSuspendedException>()),
      );
      expect(calls, equals(1));
      expect(
        created.container.read(tenantSuspendedProvider),
        equals('Este club está suspendido temporalmente'),
      );
    });
  });
}
