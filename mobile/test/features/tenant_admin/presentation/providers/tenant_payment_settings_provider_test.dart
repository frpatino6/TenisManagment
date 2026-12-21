import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/utils/friendly_error_message.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_payment_settings_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/tenant_admin_repository.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';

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
  late ProviderContainer container;

  setUp(() {
    repo = MockTenantAdminRepository();
    container = ProviderContainer(
      overrides: [tenantAdminRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(currentTenantIdProvider.notifier).update('tenant-1');
  });

  test('carga el estado de cobros desde el repositorio', () async {
    when(() => repo.getPaymentSettings()).thenAnswer(
      (_) async => const TenantPaymentSettingsModel(
        configured: true,
        isTest: false,
        enabled: true,
        status: TenantPaymentStatus.ready,
      ),
    );

    final settings = await container.read(tenantPaymentSettingsProvider.future);

    expect(settings.configured, isTrue);
    expect(settings.isTest, isFalse);
    expect(settings.enabled, isTrue);
    expect(settings.status, TenantPaymentStatus.ready);
    verify(() => repo.getPaymentSettings()).called(1);
  });

  test('guardado omite llaves vacías o enmascaradas', () async {
    TenantPaymentSettingsUpdate? captured;
    when(() => repo.updatePaymentSettings(any())).thenAnswer((
      invocation,
    ) async {
      captured =
          invocation.positionalArguments.first as TenantPaymentSettingsUpdate;
      return const TenantPaymentSettingsModel(
        configured: true,
        isTest: false,
        enabled: true,
        status: TenantPaymentStatus.ready,
      );
    });

    final update = const TenantPaymentSettingsUpdate(
      pubKey: 'pub_test_real',
      integrityKey: maskedPaymentKey,
      eventsKey: '',
      isTest: false,
      enableOnlinePayments: true,
    );

    final saved = await container
        .read(tenantPaymentSettingsActionsProvider.notifier)
        .save(update);

    expect(captured, isNotNull);
    expect(captured!.toJson(), {
      'pubKey': 'pub_test_real',
      'isTest': false,
      'enableOnlinePayments': true,
    });
    expect(saved.status, TenantPaymentStatus.ready);
    expect(
      container.read(tenantPaymentSettingsActionsProvider),
      isA<AsyncData<void>>(),
    );
  });

  test(
    'guardado con todas las llaves enmascaradas solo envía interruptores',
    () async {
      TenantPaymentSettingsUpdate? captured;
      when(() => repo.updatePaymentSettings(any())).thenAnswer((
        invocation,
      ) async {
        captured =
            invocation.positionalArguments.first as TenantPaymentSettingsUpdate;
        return const TenantPaymentSettingsModel(
          configured: true,
          isTest: true,
          enabled: false,
          status: TenantPaymentStatus.disabled,
        );
      });

      await container
          .read(tenantPaymentSettingsActionsProvider.notifier)
          .save(
            const TenantPaymentSettingsUpdate(
              pubKey: maskedPaymentKey,
              integrityKey: maskedPaymentKey,
              eventsKey: maskedPaymentKey,
              isTest: true,
              enableOnlinePayments: false,
            ),
          );

      expect(captured!.toJson(), {
        'isTest': true,
        'enableOnlinePayments': false,
      });
    },
  );

  test('error 400 del backend se conserva en español', () async {
    const message = 'La llave de integridad no tiene un formato válido';
    when(() => repo.updatePaymentSettings(any())).thenThrow(
      const ValidationException(message, code: 'INVALID_PAYMENT_SETTINGS'),
    );

    final future = container
        .read(tenantPaymentSettingsActionsProvider.notifier)
        .save(
          const TenantPaymentSettingsUpdate(
            isTest: true,
            enableOnlinePayments: false,
          ),
        );

    await expectLater(future, throwsA(isA<ValidationException>()));
    final state = container.read(tenantPaymentSettingsActionsProvider);
    expect(state, isA<AsyncError<void>>());
    expect(FriendlyErrorMessage.from(state.error), message);
    expect(FriendlyErrorMessage.from(state.error), endsWith('válido'));
  });
}
