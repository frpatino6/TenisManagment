import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/features/tenant/domain/models/directory_tenant_model.dart';
import 'package:tennis_management/features/tenant/domain/services/tenant_service.dart';
import 'package:tennis_management/features/tenant/presentation/providers/tenant_directory_provider.dart';

class MockTenantService extends Mock implements TenantService {}

void main() {
  late MockTenantService service;
  late ProviderContainer container;

  setUp(() {
    service = MockTenantService();
    container = ProviderContainer(
      overrides: [tenantDomainServiceProvider.overrideWithValue(service)],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
  });

  group('tenantDirectoryProvider', () {
    test('should return directory when service succeeds', () async {
      when(() => service.getDirectory()).thenAnswer(
        (_) async => [const DirectoryTenant(id: 't1', name: 'Club')],
      );

      final result = await container.read(tenantDirectoryProvider.future);

      expect(result.single.name, 'Club');
    });
  });

  group('joinTenantActionProvider', () {
    test('should call joinTenant and return the tenant id', () async {
      when(() => service.joinTenant('t1')).thenAnswer((_) async => 't1');

      final id = await container.read(joinTenantActionProvider)('t1');

      expect(id, 't1');
      verify(() => service.joinTenant('t1')).called(1);
    });
  });
}
