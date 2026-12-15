import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/services/http_client.dart';
import 'package:tennis_management/features/tenant/domain/models/directory_tenant_model.dart';
import 'package:tennis_management/features/tenant/domain/services/tenant_service.dart';
import 'package:tennis_management/features/tenant/domain/models/tenant_model.dart';

class MockHttpClient extends Mock implements AppHttpClient {}

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

Matcher _endsWith(String suffix) => predicate<Uri>(
  (uri) => uri.path.endsWith(suffix),
  'path ends with $suffix',
);

void main() {
  setUpAll(() => registerFallbackValue(Uri()));

  late MockHttpClient httpClient;
  late MockFirebaseAuth auth;
  late MockUser user;
  late TenantService service;

  setUp(() {
    httpClient = MockHttpClient();
    auth = MockFirebaseAuth();
    user = MockUser();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.getIdToken(true)).thenAnswer((_) async => 'token');
    service = TenantService(httpClient, auth: auth);
  });

  group('TenantService', () {
    test('getDirectory should parse the clubs list', () async {
      when(
        () => httpClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer(
        (_) async =>
            http.Response('{"data":[{"id":"t1","name":"Club Uno"}]}', 200),
      );

      final result = await service.getDirectory();

      expect(result.single.id, 't1');
      expect(result.single.name, 'Club Uno');
    });

    test('getDirectory should throw when status is not 200', () async {
      when(
        () => httpClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response('', 500));

      expect(service.getDirectory(), throwsException);
    });

    test('getDirectory should fail when there is no user', () async {
      when(() => auth.currentUser).thenReturn(null);

      expect(service.getDirectory(), throwsException);
    });

    group('joinTenant', () {
      void stubPost(int status, [String body = '{}']) {
        when(
          () => httpClient.post(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(body, status));
      }

      for (final status in [200, 201]) {
        test('should return tenant id on $status', () async {
          stubPost(
            status,
            '{"success":true,"data":{"tenantId":"t1","name":"C"}}',
          );

          final id = await service.joinTenant('t1');

          expect(id, 't1');
          verify(
            () => httpClient.post(
              any(that: _endsWith('/tenants/t1/join')),
              headers: any(named: 'headers'),
            ),
          ).called(1);
        });
      }

      for (final entry in {
        404: 'Este club ya no está disponible',
        429: 'Demasiadas peticiones. Inténtalo de nuevo más tarde',
      }.entries) {
        test('should throw JoinTenantException on ${entry.key}', () async {
          stubPost(entry.key);

          await expectLater(
            service.joinTenant('t1'),
            throwsA(
              isA<JoinTenantException>()
                  .having((e) => e.statusCode, 'statusCode', entry.key)
                  .having((e) => e.message, 'message', entry.value),
            ),
          );
        });
      }
    });
  });

  group('TenantModel', () {
    test('should parse tenant model from JSON correctly', () {
      final json = {
        'id': 'tenant-123',
        'name': 'Centro A',
        'slug': 'centro-a',
        'domain': 'centroa.example.com',
        'isActive': true,
        'logo': 'https://example.com/logo.png',
        'config': {'logo': 'https://example.com/logo.png'},
        'createdAt': '2025-01-01T00:00:00Z',
        'updatedAt': '2025-01-01T00:00:00Z',
      };

      final tenant = TenantModel.fromJson(json);

      expect(tenant.id, equals('tenant-123'));
      expect(tenant.name, equals('Centro A'));
      expect(tenant.slug, equals('centro-a'));
      expect(tenant.domain, equals('centroa.example.com'));
      expect(tenant.isActive, isTrue);
      expect(tenant.logo, equals('https://example.com/logo.png'));
    });

    test('should handle tenant model with missing optional fields', () {
      final json = {
        'id': 'tenant-123',
        'name': 'Centro B',
        'slug': 'centro-b',
        'isActive': true,
      };

      final tenant = TenantModel.fromJson(json);

      expect(tenant.id, equals('tenant-123'));
      expect(tenant.name, equals('Centro B'));
      expect(tenant.domain, isNull);
      expect(tenant.logo, isNull);
      expect(tenant.isActive, isTrue);
    });

    test('should convert tenant model to JSON correctly', () {
      final tenant = TenantModel(
        id: 'tenant-123',
        name: 'Centro A',
        slug: 'centro-a',
        isActive: true,
        logo: 'https://example.com/logo.png',
      );

      final json = tenant.toJson();

      expect(json['id'], equals('tenant-123'));
      expect(json['name'], equals('Centro A'));
      expect(json['slug'], equals('centro-a'));
      expect(json['isActive'], isTrue);
      expect(json['logo'], equals('https://example.com/logo.png'));
    });

    test('should handle alternative JSON format (tenantId, tenantName)', () {
      final json = {
        'tenantId': 'tenant-123',
        'tenantName': 'Centro C',
        'tenantSlug': 'centro-c',
        'isActive': true,
      };

      final tenant = TenantModel.fromJson(json);

      expect(tenant.id, equals('tenant-123'));
      expect(tenant.name, equals('Centro C'));
      expect(tenant.slug, equals('centro-c'));
    });
  });
}
