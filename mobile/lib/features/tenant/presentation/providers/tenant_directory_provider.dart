import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/directory_tenant_model.dart';
import '../../domain/services/tenant_service.dart' as tenant_domain;

final tenantDirectoryProvider =
    FutureProvider.autoDispose<List<DirectoryTenant>>((ref) {
      return ref
          .watch(tenant_domain.tenantDomainServiceProvider)
          .getDirectory();
    });

final joinTenantActionProvider = Provider<Future<String> Function(String)>((
  ref,
) {
  return (tenantId) =>
      ref.read(tenant_domain.tenantDomainServiceProvider).joinTenant(tenantId);
});
