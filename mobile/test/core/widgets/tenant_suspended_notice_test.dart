import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/core/providers/tenant_suspension_provider.dart';
import 'package:tennis_management/core/services/http_client.dart';
import 'package:tennis_management/core/widgets/tenant_suspended_notice.dart';

void main() {
  group('TenantSuspendedNotice', () {
    testWidgets('shows the backend message and has no retry action', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container
          .read(tenantSuspendedProvider.notifier)
          .show('Este club está suspendido temporalmente');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: TenantSuspendedNotice(
              child: Scaffold(body: Text('Contenido del club')),
            ),
          ),
        ),
      );

      expect(
        find.text('Este club está suspendido temporalmente'),
        findsOneWidget,
      );
      expect(find.text('Contenido del club'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);

      await tester.tap(find.text('Entendido'));
      await tester.pump();

      expect(
        find.text('Este club está suspendido temporalmente'),
        findsNothing,
      );
      expect(container.read(tenantSuspendedProvider), isNull);
    });

    testWidgets('shows only the child when there is no notice', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: TenantSuspendedNotice(
              child: Scaffold(body: Text('Contenido del club')),
            ),
          ),
        ),
      );

      expect(find.text('Contenido del club'), findsOneWidget);
      expect(find.text('Entendido'), findsNothing);
    });

    testWidgets('appears after the HTTP client receives TENANT_SUSPENDED', (
      tester,
    ) async {
      final mockClient = MockClient(
        (request) async => http.Response(
          jsonEncode({
            'success': false,
            'message': 'Este club está suspendido temporalmente',
            'code': 'TENANT_SUSPENDED',
          }),
          403,
        ),
      );
      final container = ProviderContainer(
        overrides: [
          appHttpClientProvider.overrideWith(
            (ref) => AppHttpClient(ref, client: mockClient),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: TenantSuspendedNotice(
              child: Scaffold(body: Text('Contenido del club')),
            ),
          ),
        ),
      );

      final client = container.read(appHttpClientProvider);
      await expectLater(
        client.post(
          Uri.parse('https://example.com/api/student-dashboard/book-court'),
          body: '{}',
        ),
        throwsA(isA<TenantSuspendedException>()),
      );

      await tester.pump();

      expect(
        find.text('Este club está suspendido temporalmente'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsNothing);
    });
  });
}
