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
import 'package:tennis_management/features/payment/domain/services/payment_service.dart';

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

  ({PaymentService service, ProviderContainer container}) createService(
    http.Client client,
  ) {
    final container = ProviderContainer(
      overrides: [
        appHttpClientProvider.overrideWith(
          (ref) => AppHttpClient(ref, client: client),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(currentTenantIdProvider.notifier).update('tenant-1');
    final service = PaymentService(
      firebaseAuth: auth,
      httpClient: container.read(appHttpClientProvider),
    );
    return (service: service, container: container);
  }

  group('PaymentService', () {
    test(
      'initPayment sends X-Tenant-ID and throws on TENANT_SUSPENDED',
      () async {
        String? tenantHeader;
        final mockClient = MockClient((request) async {
          tenantHeader = request.headers['X-Tenant-ID'];
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Este club está suspendido temporalmente',
              'code': 'TENANT_SUSPENDED',
            }),
            403,
          );
        });
        final created = createService(mockClient);

        await expectLater(
          created.service.initPayment(10000, 'tenant-1'),
          throwsA(isA<TenantSuspendedException>()),
        );
        expect(tenantHeader, equals('tenant-1'));
        expect(
          created.container.read(tenantSuspendedProvider),
          equals('Este club está suspendido temporalmente'),
        );
      },
    );
  });
}
