import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_config_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/tenant_admin_repository.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/directory_listing_switch.dart';

class MockTenantAdminRepository extends Mock implements TenantAdminRepository {}

void main() {
  late MockTenantAdminRepository repository;

  setUp(() {
    repository = MockTenantAdminRepository();
  });

  Future<void> pump(WidgetTester tester, {bool listed = true}) async {
    when(() => repository.getTenantInfo()).thenAnswer(
      (_) async => TenantConfigModel(
        id: 't1',
        name: 'Club',
        slug: 'club',
        isActive: true,
        listedInDirectory: listed,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tenantAdminRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DirectoryListingSwitch()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('DirectoryListingSwitch', () {
    testWidgets('should be on by default', (tester) async {
      await pump(tester);

      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(
        find.text('Los alumnos pueden encontrar el club y pedir ingreso'),
        findsOneWidget,
      );
    });

    testWidgets('should start off when club info says it is not listed', (
      tester,
    ) async {
      await pump(tester, listed: false);

      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(
        find.text('Club privado: solo se entra con el código'),
        findsOneWidget,
      );
    });

    testWidgets('should persist and show private text when toggled off', (
      tester,
    ) async {
      when(
        () => repository.setListedInDirectory(false),
      ).thenAnswer((_) async => false);
      await pump(tester);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      verify(() => repository.setListedInDirectory(false)).called(1);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(
        find.text('Club privado: solo se entra con el código'),
        findsOneWidget,
      );
    });

    testWidgets('should revert and show error when update fails', (
      tester,
    ) async {
      when(
        () => repository.setListedInDirectory(false),
      ).thenThrow(Exception('boom'));
      await pump(tester);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(find.textContaining('No se pudo actualizar'), findsOneWidget);
      expect(find.textContaining('boom'), findsNothing);
    });
  });
}
