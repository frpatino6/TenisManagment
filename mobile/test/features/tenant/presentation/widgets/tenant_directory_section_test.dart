import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/features/tenant/domain/models/directory_tenant_model.dart';
import 'package:tennis_management/features/tenant/domain/services/tenant_service.dart';
import 'package:tennis_management/features/tenant/presentation/widgets/tenant_directory_section.dart';

class MockTenantService extends Mock implements TenantService {}

void main() {
  late MockTenantService service;
  late List<String> joined;

  setUp(() {
    service = MockTenantService();
    joined = [];
    when(() => service.getDirectory()).thenAnswer(
      (_) async => [const DirectoryTenant(id: 't1', name: 'Club Norte')],
    );
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [tenantDomainServiceProvider.overrideWithValue(service)],
        child: MaterialApp(
          home: Scaffold(
            body: TenantDirectorySection(
              onJoined: (id) async => joined.add(id),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('TenantDirectorySection', () {
    testWidgets('should show loading on first frame', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [tenantDomainServiceProvider.overrideWithValue(service)],
          child: MaterialApp(
            home: Scaffold(
              body: TenantDirectorySection(onJoined: (_) async {}),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('should list clubs with join button', (tester) async {
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('Club Norte'), findsOneWidget);
      expect(find.text('Unirme'), findsOneWidget);
    });

    testWidgets('should join and notify when tapping join', (tester) async {
      when(() => service.joinTenant('t1')).thenAnswer((_) async => 't1');
      await pump(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Unirme'));
      await tester.pumpAndSettle();

      verify(() => service.joinTenant('t1')).called(1);
      expect(joined, ['t1']);
    });

    testWidgets('should show server message on failure', (tester) async {
      when(() => service.joinTenant('t1')).thenThrow(
        const JoinTenantException('Este club ya no está disponible', 404),
      );
      await pump(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Unirme'));
      await tester.pumpAndSettle();

      expect(find.text('Este club ya no está disponible'), findsOneWidget);
      expect(joined, isEmpty);
    });

    testWidgets('should show generic message on unexpected error', (
      tester,
    ) async {
      when(() => service.joinTenant('t1')).thenThrow(Exception('boom'));
      await pump(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Unirme'));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo unir al club'), findsOneWidget);
    });

    testWidgets('should show empty message when directory is empty', (
      tester,
    ) async {
      when(() => service.getDirectory()).thenAnswer((_) async => []);
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.textContaining('No hay clubes disponibles'), findsOneWidget);
    });

    testWidgets('should show error and retry when directory fails', (
      tester,
    ) async {
      when(() => service.getDirectory()).thenThrow(Exception('boom'));
      await pump(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('No se pudo cargar el directorio de clubes'),
        findsOneWidget,
      );

      when(() => service.getDirectory()).thenAnswer(
        (_) async => [const DirectoryTenant(id: 't1', name: 'Club Norte')],
      );
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Unirme'), findsOneWidget);
    });
  });
}
