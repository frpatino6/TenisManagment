import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/core/config/app_config.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/utils/currency_utils.dart';
import 'package:tennis_management/features/payment/presentation/widgets/payment_dialog.dart';
import 'package:tennis_management/features/student/presentation/providers/student_provider.dart';
import 'package:tennis_management/features/student/presentation/screens/my_balance_screen.dart';
import 'package:tennis_management/features/tenant/domain/models/tenant_model.dart';

void main() {
  late Duration originalDuration;
  late Curve originalCurve;

  setUpAll(() {
    originalDuration = Animate.defaultDuration;
    originalCurve = Animate.defaultCurve;
    Animate.defaultDuration = Duration.zero;
    Animate.defaultCurve = Curves.linear;
  });

  tearDownAll(() {
    Animate.defaultDuration = originalDuration;
    Animate.defaultCurve = originalCurve;
  });

  group('MyBalanceScreen', () {
    testWidgets('should show syncing overlay when balance is syncing', (
      WidgetTester tester,
    ) async {
      final testTenant = TenantModel(
        id: 'tenant-1',
        name: 'Test Center',
        slug: 'test-center',
        isActive: true,
        config: {
          'payments': {
            'enableOnlinePayments': true,
            'wompi': {'pubKey': 'test-key'},
          },
        },
      );

      final container = ProviderContainer(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          studentInfoProvider.overrideWith(
            (ref) async => {
              'balance': 10000,
              'totalSpent': 20000,
              'totalClasses': 3,
              'totalPayments': 2,
            },
          ),
          currentTenantProvider.overrideWith((ref) async => testTenant),
        ],
      );

      container.read(balanceSyncProvider.notifier).start();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MyBalanceScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      expect(find.text('Actualizando saldo...'), findsOneWidget);

      await tester.pumpWidget(Container());
      container.dispose();
    });

    testWidgets('should pass redirectUrl to PaymentDialog', (
      WidgetTester tester,
    ) async {
      final testTenant = TenantModel(
        id: 'tenant-1',
        name: 'Test Center',
        slug: 'test-center',
        isActive: true,
        config: {
          'payments': {
            'enableOnlinePayments': true,
            'wompi': {'pubKey': 'test-key'},
          },
        },
      );

      final container = ProviderContainer(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          studentInfoProvider.overrideWith(
            (ref) async => {
              'balance': 10000,
              'totalSpent': 20000,
              'totalClasses': 3,
              'totalPayments': 2,
            },
          ),
          currentTenantProvider.overrideWith((ref) async => testTenant),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MyBalanceScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      await tester.ensureVisible(find.text('Recargar Saldo'));
      await tester.tap(find.text('Recargar Saldo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      final dialog = tester.widget<PaymentDialog>(find.byType(PaymentDialog));
      expect(dialog.redirectUrl, equals(AppConfig.paymentRedirectUrl));

      await tester.pumpWidget(Container());
      container.dispose();
    });

    testWidgets('should stop syncing when payment fails', (
      WidgetTester tester,
    ) async {
      final testTenant = TenantModel(
        id: 'tenant-1',
        name: 'Test Center',
        slug: 'test-center',
        isActive: true,
        config: {
          'payments': {
            'enableOnlinePayments': true,
            'wompi': {'pubKey': 'test-key'},
          },
        },
      );

      final container = ProviderContainer(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          studentInfoProvider.overrideWith(
            (ref) async => {
              'balance': 10000,
              'totalSpent': 20000,
              'totalClasses': 3,
              'totalPayments': 2,
            },
          ),
          currentTenantProvider.overrideWith((ref) async => testTenant),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MyBalanceScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      await tester.ensureVisible(find.text('Recargar Saldo'));
      await tester.tap(find.text('Recargar Saldo'));
      await tester.pump();

      final dialog = tester.widget<PaymentDialog>(find.byType(PaymentDialog));
      dialog.onPaymentStart?.call();
      await tester.pump();

      expect(find.text('Actualizando saldo...'), findsOneWidget);

      dialog.onPaymentFailed?.call();
      await tester.pump();

      expect(find.text('Actualizando saldo...'), findsNothing);

      await tester.tap(find.text('Cancelar'));
      await tester.pump();

      await tester.pumpWidget(Container());
      container.dispose();
    });

    testWidgets('should stop syncing when payment is pending', (
      WidgetTester tester,
    ) async {
      final testTenant = TenantModel(
        id: 'tenant-1',
        name: 'Test Center',
        slug: 'test-center',
        isActive: true,
        config: {
          'payments': {
            'enableOnlinePayments': true,
            'wompi': {'pubKey': 'test-key'},
          },
        },
      );

      final container = ProviderContainer(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          studentInfoProvider.overrideWith(
            (ref) async => {
              'balance': 10000,
              'totalSpent': 20000,
              'totalClasses': 3,
              'totalPayments': 2,
            },
          ),
          currentTenantProvider.overrideWith((ref) async => testTenant),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MyBalanceScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      await tester.ensureVisible(find.text('Recargar Saldo'));
      await tester.tap(find.text('Recargar Saldo'));
      await tester.pump();

      final dialog = tester.widget<PaymentDialog>(find.byType(PaymentDialog));
      dialog.onPaymentStart?.call();
      await tester.pump();

      expect(find.text('Actualizando saldo...'), findsOneWidget);

      dialog.onPaymentPending?.call();
      await tester.pump();

      expect(find.text('Actualizando saldo...'), findsNothing);

      await tester.tap(find.text('Cancelar'));
      await tester.pump();

      await tester.pumpWidget(Container());
      container.dispose();
    });

    testWidgets('should not clip large currency values on narrow screens', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const largeBalance = 1234567890.0;
      const largeSpent = 9876543210.0;
      final container = ProviderContainer(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          studentInfoProvider.overrideWith(
            (ref) async => {
              'balance': largeBalance,
              'availableBalance': largeBalance,
              'currentDebt': 0.0,
              'totalSpent': largeSpent,
              'totalClasses': 120,
              'totalPayments': 45,
            },
          ),
          currentTenantProvider.overrideWith((ref) async => null),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MyBalanceScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      expect(tester.takeException(), isNull);
      expect(find.byType(FittedBox), findsWidgets);
      expect(find.text(CurrencyUtils.format(largeBalance)), findsWidgets);
      expect(find.text(CurrencyUtils.format(largeSpent)), findsOneWidget);

      await tester.pumpWidget(Container());
      container.dispose();
    });

    testWidgets('hides write actions when club is suspended', (tester) async {
      final suspendedTenant = TenantModel(
        id: 'tenant-1',
        name: 'Test Center',
        slug: 'test-center',
        isActive: true,
        tenantActive: false,
        config: {
          'payments': {
            'enableOnlinePayments': true,
            'wompi': {'pubKey': 'test-key'},
          },
        },
      );

      final container = ProviderContainer(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          studentInfoProvider.overrideWith(
            (ref) async => {
              'balance': 10000,
              'totalSpent': 20000,
              'totalClasses': 3,
              'totalPayments': 2,
            },
          ),
          currentTenantProvider.overrideWith((ref) async => suspendedTenant),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MyBalanceScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      expect(find.text('club suspendido'), findsOneWidget);
      expect(find.byType(FrostedScaffold), findsOneWidget);
      expect(find.text('Recargar Saldo'), findsNothing);
      expect(find.text('Reservar Nueva Clase'), findsNothing);
      expect(find.text('Ver Mis Reservas'), findsOneWidget);
      expect(find.text('Ver movimientos'), findsOneWidget);

      await tester.pumpWidget(Container());
      container.dispose();
    });
  });
}
