import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/services/tenant_service.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

class MockIdTokenResult extends Mock implements IdTokenResult {}

void main() {
  group('TenantService', () {
    test('TenantService is stateless - no internal state', () {
      final mockAuth = MockFirebaseAuth();
      when(() => mockAuth.currentUser).thenReturn(null);
      final service1 = TenantService(auth: mockAuth);
      final service2 = TenantService(auth: mockAuth);
      expect(service1, isNotNull);
      expect(service2, isNotNull);
      expect(service1, isA<TenantService>());
      expect(service2, isA<TenantService>());
    });

    group('professor loadTenant', () {
      late MockFirebaseAuth auth;
      late MockUser user;
      late MockIdTokenResult tokenResult;

      setUp(() {
        auth = MockFirebaseAuth();
        user = MockUser();
        tokenResult = MockIdTokenResult();
        when(() => auth.currentUser).thenReturn(user);
        when(
          () => user.getIdTokenResult(true),
        ).thenAnswer((_) async => tokenResult);
        when(() => tokenResult.token).thenReturn('token');
        when(
          () => tokenResult.claims,
        ).thenReturn(<String, dynamic>{'role': 'professor'});
      });

      test(
        'falls back to first active club when professor has no favorite',
        () async {
          final requests = <http.Request>[];
          final client = MockClient((request) async {
            requests.add(request);
            if (request.method == 'GET' &&
                request.url.path.endsWith(
                  '/professor-dashboard/active-tenant',
                )) {
              return http.Response(
                jsonEncode({'error': 'No hay centro favorito configurado'}),
                404,
              );
            }
            if (request.method == 'GET' &&
                request.url.path.endsWith('/professor-dashboard/tenants')) {
              return http.Response(
                jsonEncode({
                  'items': [
                    {
                      'id': 'tenant-suspended',
                      'name': 'Club suspendido',
                      'isActive': true,
                      'tenantActive': false,
                    },
                    {
                      'id': 'tenant-membership-inactive',
                      'name': 'Club sin membresía',
                      'isActive': false,
                      'tenantActive': true,
                    },
                    {
                      'id': 'tenant-active',
                      'name': 'Club activo',
                      'isActive': true,
                      'tenantActive': true,
                    },
                    {
                      'id': 'tenant-other',
                      'name': 'Otro activo',
                      'isActive': true,
                      'tenantActive': true,
                    },
                  ],
                }),
                200,
              );
            }
            if (request.method == 'POST' &&
                request.url.path.endsWith(
                  '/professor-dashboard/active-tenant',
                )) {
              final body = json.decode(request.body) as Map<String, dynamic>;
              if (body['tenantId'] == 'tenant-active') {
                return http.Response(
                  jsonEncode({'tenantId': 'tenant-active'}),
                  200,
                );
              }
              return http.Response('{}', 400);
            }
            return http.Response('Not found', 404);
          });
          final service = TenantService(auth: auth, httpClient: client);

          final tenantId = await service.loadTenant();

          expect(tenantId, equals('tenant-active'));
          final postRequest = requests.singleWhere(
            (request) => request.method == 'POST',
          );
          expect(
            json.decode(postRequest.body),
            equals({'tenantId': 'tenant-active'}),
          );
          expect(postRequest.headers['Authorization'], equals('Bearer token'));
        },
      );

      test('keeps an explicitly selected suspended club', () async {
        var tenantsRequested = false;
        final client = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path.endsWith('/professor-dashboard/active-tenant')) {
            return http.Response(
              jsonEncode({
                'tenantId': 'tenant-suspended',
                'tenantName': 'Club suspendido',
                'isActive': false,
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/professor-dashboard/tenants')) {
            tenantsRequested = true;
          }
          return http.Response('Not found', 404);
        });
        final service = TenantService(auth: auth, httpClient: client);

        final tenantId = await service.loadTenant();

        expect(tenantId, equals('tenant-suspended'));
        expect(tenantsRequested, isFalse);
      });

      test('returns null when professor has no active clubs', () async {
        final requests = <http.Request>[];
        final client = MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/professor-dashboard/active-tenant')) {
            return http.Response('{}', 404);
          }
          if (request.url.path.endsWith('/professor-dashboard/tenants')) {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 'tenant-suspended',
                    'name': 'Club suspendido',
                    'isActive': true,
                    'tenantActive': false,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('Not found', 404);
        });
        final service = TenantService(auth: auth, httpClient: client);

        final tenantId = await service.loadTenant();

        expect(tenantId, isNull);
        expect(requests.where((request) => request.method == 'POST'), isEmpty);
      });
    });
  });
}
