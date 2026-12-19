import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/http_client.dart';
import '../../domain/models/owner_models.dart';
import '../../domain/repositories/owner_panel_repository.dart';
import '../../infrastructure/repositories/http_owner_panel_repository.dart';

final ownerPanelRepositoryProvider = Provider<OwnerPanelRepository>(
  (ref) => HttpOwnerPanelRepository(ref.watch(appHttpClientProvider)),
);

class TenantSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String value) => state = value.trim();
}

final tenantSearchProvider = NotifierProvider<TenantSearchNotifier, String>(
  TenantSearchNotifier.new,
);

class OwnerTenantsNotifier extends AsyncNotifier<List<OwnerTenant>> {
  @override
  Future<List<OwnerTenant>> build() {
    final search = ref.watch(tenantSearchProvider);
    return ref.read(ownerPanelRepositoryProvider).listTenants(search: search);
  }

  Future<void> setActive(OwnerTenant tenant, {required bool active}) async {
    await ref
        .read(ownerPanelRepositoryProvider)
        .setTenantActive(tenant.id, active: active);
    final current = state.value;
    if (current == null) return;
    state = AsyncData([
      for (final item in current)
        item.id == tenant.id ? item.copyWith(isActive: active) : item,
    ]);
    ref.invalidate(ownerAuditProvider);
    ref.invalidate(ownerMetricsProvider);
  }
}

final ownerTenantsProvider =
    AsyncNotifierProvider<OwnerTenantsNotifier, List<OwnerTenant>>(
      OwnerTenantsNotifier.new,
      retry: (_, _) => null,
    );

class LeadStatusFilterNotifier extends Notifier<LeadStatus?> {
  @override
  LeadStatus? build() => null;

  void select(LeadStatus? status) => state = status;
}

final leadStatusFilterProvider =
    NotifierProvider<LeadStatusFilterNotifier, LeadStatus?>(
      LeadStatusFilterNotifier.new,
    );

class OwnerLeadsNotifier extends AsyncNotifier<PageResult<OwnerLead>> {
  @override
  Future<PageResult<OwnerLead>> build() {
    final status = ref.watch(leadStatusFilterProvider);
    return ref.read(ownerPanelRepositoryProvider).listLeads(status: status);
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore) return;
    final status = ref.read(leadStatusFilterProvider);
    final next = await ref
        .read(ownerPanelRepositoryProvider)
        .listLeads(status: status, page: current.page + 1);
    state = AsyncData(
      PageResult(
        items: [...current.items, ...next.items],
        total: next.total,
        page: next.page,
        limit: next.limit,
      ),
    );
  }

  Future<void> changeStatus(OwnerLead lead, LeadStatus status) async {
    final updated = await ref
        .read(ownerPanelRepositoryProvider)
        .updateLeadStatus(lead.id, status);
    final current = state.value;
    if (current == null) return;
    final filter = ref.read(leadStatusFilterProvider);
    final items = [
      for (final item in current.items)
        if (item.id != lead.id)
          item
        else if (filter == null || filter == updated.status)
          updated,
    ];
    state = AsyncData(
      PageResult(
        items: items,
        total: current.total - (current.items.length - items.length),
        page: current.page,
        limit: current.limit,
      ),
    );
  }
}

final ownerLeadsProvider =
    AsyncNotifierProvider<OwnerLeadsNotifier, PageResult<OwnerLead>>(
      OwnerLeadsNotifier.new,
      retry: (_, _) => null,
    );

final ownerMetricsProvider = FutureProvider.autoDispose<OwnerMetrics>(
  (ref) => ref.read(ownerPanelRepositoryProvider).getMetrics(),
  retry: (_, _) => null,
);

class OwnerAuditNotifier extends AsyncNotifier<PageResult<AuditEntry>> {
  @override
  Future<PageResult<AuditEntry>> build() =>
      ref.read(ownerPanelRepositoryProvider).listAudit();

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore) return;
    final next = await ref
        .read(ownerPanelRepositoryProvider)
        .listAudit(page: current.page + 1);
    state = AsyncData(
      PageResult(
        items: [...current.items, ...next.items],
        total: next.total,
        page: next.page,
        limit: next.limit,
      ),
    );
  }
}

final ownerAuditProvider =
    AsyncNotifierProvider<OwnerAuditNotifier, PageResult<AuditEntry>>(
      OwnerAuditNotifier.new,
      retry: (_, _) => null,
    );
