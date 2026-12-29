import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/providers/tenant_suspension_provider.dart';

void main() {
  group('TenantSuspendedNotifier', () {
    test('starts without a notice', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(tenantSuspendedProvider), isNull);
    });

    test('shows the backend message', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(tenantSuspendedProvider.notifier)
          .show('Este club está suspendido temporalmente');

      expect(
        container.read(tenantSuspendedProvider),
        equals('Este club está suspendido temporalmente'),
      );
    });

    test('clears the notice', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(tenantSuspendedProvider.notifier);

      notifier.show('Este club está suspendido temporalmente');
      notifier.clear();

      expect(container.read(tenantSuspendedProvider), isNull);
    });
  });
}
