import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_payment_settings_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/tenant_admin_repository.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_payment_settings_screen.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';

class MockTenantAdminRepository extends Mock implements TenantAdminRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const TenantPaymentSettingsUpdate(
        isTest: true,
        enableOnlinePayments: false,
      ),
    );
  });

  late MockTenantAdminRepository repo;

  setUp(() {
    repo = MockTenantAdminRepository();
  });

  Widget buildWidget(TenantPaymentSettingsModel settings) {
    return ProviderScope(
      overrides: [
        frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
        tenantPaymentSettingsProvider.overrideWithValue(
          AsyncValue.data(settings),
        ),
        tenantAdminRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(home: TenantPaymentSettingsScreen()),
    );
  }

  const readySettings = TenantPaymentSettingsModel(
    configured: true,
    isTest: true,
    enabled: true,
    status: TenantPaymentStatus.ready,
  );

  const pendingSettings = TenantPaymentSettingsModel(
    configured: false,
    isTest: true,
    enabled: false,
    status: TenantPaymentStatus.pendingConfiguration,
  );

  testWidgets('muestra campos de llaves, interruptores y botón guardar', (
    tester,
  ) async {
    await tester.pumpWidget(buildWidget(readySettings));
    await tester.pumpAndSettle();

    expect(find.text('Cobros en Línea'), findsOneWidget);
    expect(find.text('Llave pública (pubKey)'), findsOneWidget);
    expect(find.text('Llave de integridad (integrityKey)'), findsOneWidget);
    expect(find.text('Llave de eventos (eventsKey)'), findsOneWidget);
    expect(find.text('Modo de pruebas'), findsOneWidget);
    expect(find.text('Activar cobros online'), findsOneWidget);
    expect(find.text('Guardar cambios'), findsOneWidget);
    expect(find.text('Cobros online activos'), findsOneWidget);
    expect(find.text(maskedPaymentKey), findsNWidgets(3));
  });

  testWidgets(
    'interruptor de activación bloqueado sin configuración completa',
    (tester) async {
      await tester.pumpWidget(buildWidget(pendingSettings));
      await tester.pumpAndSettle();

      final enableTile = find.ancestor(
        of: find.text('Activar cobros online'),
        matching: find.byType(SwitchListTile),
      );
      final tile = tester.widget<SwitchListTile>(enableTile);
      expect(tile.onChanged, isNull);
      expect(tile.value, isFalse);
      expect(
        find.text('Completa las tres llaves de Wompi para poder activarlo.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('estado pending_configuration visible', (tester) async {
    await tester.pumpWidget(buildWidget(pendingSettings));
    await tester.pumpAndSettle();

    expect(find.text('Pendiente de configurar'), findsOneWidget);
    expect(find.text('Aún no hay llaves de Wompi guardadas'), findsOneWidget);
  });

  testWidgets('muestra error 400 del backend en español al guardar', (
    tester,
  ) async {
    const message = 'La llave pública debe iniciar con pub_test_ o pub_prod_';
    when(() => repo.updatePaymentSettings(any())).thenThrow(
      const ValidationException(message, code: 'INVALID_PAYMENT_SETTINGS'),
    );

    await tester.pumpWidget(buildWidget(readySettings));
    await tester.pumpAndSettle();

    final saveButton = find.text('Guardar cambios');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text(message), findsOneWidget);
  });

  testWidgets('guardar con llaves enmascaradas no reenvía secretos', (
    tester,
  ) async {
    TenantPaymentSettingsUpdate? captured;
    when(() => repo.updatePaymentSettings(any())).thenAnswer((
      invocation,
    ) async {
      captured =
          invocation.positionalArguments.first as TenantPaymentSettingsUpdate;
      return readySettings;
    });

    await tester.pumpWidget(buildWidget(readySettings));
    await tester.pumpAndSettle();

    final saveButton = find.text('Guardar cambios');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.toJson(), {'isTest': true, 'enableOnlinePayments': true});
    expect(find.text('Configuración de cobros guardada'), findsOneWidget);
  });

  testWidgets(
    'pending_configuration conserva el flag deseado al completar llaves',
    (tester) async {
      TenantPaymentSettingsUpdate? captured;
      when(() => repo.updatePaymentSettings(any())).thenAnswer((
        invocation,
      ) async {
        captured =
            invocation.positionalArguments.first as TenantPaymentSettingsUpdate;
        return readySettings;
      });

      await tester.pumpWidget(buildWidget(pendingSettings));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'pub_test_abc123');
      await tester.enterText(fields.at(1), 'test_integrity_abc123');
      await tester.enterText(fields.at(2), 'test_events_abc123');
      await tester.pump();

      final enableTile = find.ancestor(
        of: find.text('Activar cobros online'),
        matching: find.byType(SwitchListTile),
      );
      final tile = tester.widget<SwitchListTile>(enableTile);
      expect(tile.onChanged, isNotNull);
      expect(tile.value, isTrue);

      final saveButton = find.text('Guardar cambios');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(captured?.enableOnlinePayments, isTrue);
      expect(captured?.toJson(), {
        'pubKey': 'pub_test_abc123',
        'integrityKey': 'test_integrity_abc123',
        'eventsKey': 'test_events_abc123',
        'isTest': true,
        'enableOnlinePayments': true,
      });
    },
  );
}
