import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/core/services/http_client.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_payment_settings_model.dart';
import 'package:tennis_management/features/tenant_admin/infrastructure/repositories/tenant_admin_repository_impl.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

class MockAppHttpClient extends Mock implements AppHttpClient {}

void main() {
  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  group('TenantAdminRepositoryImpl payment settings', () {
    late TenantAdminRepositoryImpl repository;
    late MockFirebaseAuth mockAuth;
    late MockUser mockUser;
    late MockAppHttpClient mockHttpClient;

    setUp(() {
      mockAuth = MockFirebaseAuth();
      mockUser = MockUser();
      mockHttpClient = MockAppHttpClient();

      repository = TenantAdminRepositoryImpl(
        httpClient: mockHttpClient,
        auth: mockAuth,
      );

      when(() => mockAuth.currentUser).thenReturn(mockUser);
      when(
        () => mockUser.getIdToken(any()),
      ).thenAnswer((_) async => 'fake-token');
    });

    test('getPaymentSettings parsea data sin llaves', () async {
      when(
        () => mockHttpClient.get(
          any(),
          headers: any(named: 'headers'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'configured': true,
              'isTest': false,
              'enabled': true,
              'status': 'ready',
            },
          }),
          200,
        ),
      );

      final result = await repository.getPaymentSettings();

      expect(result.configured, isTrue);
      expect(result.isTest, isFalse);
      expect(result.enabled, isTrue);
      expect(result.status, TenantPaymentStatus.ready);
    });

    test('updatePaymentSettings envía solo llaves modificadas', () async {
      Map<String, dynamic>? sentBody;
      when(
        () => mockHttpClient.put(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((invocation) async {
        sentBody =
            jsonDecode(invocation.namedArguments[#body] as String)
                as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'configured': true,
              'isTest': false,
              'enabled': true,
              'status': 'ready',
            },
          }),
          200,
        );
      });

      final saved = await repository.updatePaymentSettings(
        const TenantPaymentSettingsUpdate(
          pubKey: 'pub_test_nueva',
          integrityKey: maskedPaymentKey,
          eventsKey: '',
          isTest: false,
          enableOnlinePayments: true,
        ),
      );

      expect(sentBody, {
        'pubKey': 'pub_test_nueva',
        'isTest': false,
        'enableOnlinePayments': true,
      });
      expect(sentBody!.containsKey('integrityKey'), isFalse);
      expect(sentBody!.containsKey('eventsKey'), isFalse);
      expect(saved.status, TenantPaymentStatus.ready);
    });

    test('updatePaymentSettings traduce 400 a mensaje en español', () async {
      when(
        () => mockHttpClient.put(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'success': false,
            'message':
                'La llave pública debe iniciar con pub_test_ o pub_prod_',
          }),
          400,
        ),
      );

      await expectLater(
        repository.updatePaymentSettings(
          const TenantPaymentSettingsUpdate(
            pubKey: 'invalida',
            isTest: true,
            enableOnlinePayments: false,
          ),
        ),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.userMessage,
            'userMessage',
            'La llave pública debe iniciar con pub_test_ o pub_prod_',
          ),
        ),
      );
    });

    test(
      'updatePaymentSettings con 400 sin mensaje usa texto en español',
      () async {
        when(
          () => mockHttpClient.put(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) async => http.Response('{"success":false}', 400));

        await expectLater(
          repository.updatePaymentSettings(
            const TenantPaymentSettingsUpdate(
              pubKey: 'invalida',
              isTest: true,
              enableOnlinePayments: false,
            ),
          ),
          throwsA(
            isA<ValidationException>().having(
              (e) => e.userMessage,
              'userMessage',
              'Revisa las llaves de Wompi: el formato no es válido',
            ),
          ),
        );
      },
    );
  });
}
