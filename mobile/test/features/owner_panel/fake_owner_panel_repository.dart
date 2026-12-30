import 'package:tennis_management/features/owner_panel/domain/models/owner_models.dart';
import 'package:tennis_management/features/owner_panel/domain/repositories/owner_panel_repository.dart';

class FakeOwnerPanelRepository implements OwnerPanelRepository {
  List<OwnerTenant> tenants = const [];
  List<OwnerLead> leads = const [];
  List<AuditEntry> audit = const [];
  OwnerMetrics metrics = const OwnerMetrics(
    collected: 1500,
    pending: 300,
    totalTenants: 3,
    activeTenants: 2,
  );
  Object? error;
  int? total;
  final searches = <String?>[];
  final activations = <String>[];
  final statusChanges = <String>[];

  void _check() {
    if (error != null) throw error!;
  }

  @override
  Future<List<OwnerTenant>> listTenants({String? search}) async {
    _check();
    searches.add(search);
    return tenants;
  }

  @override
  Future<void> setTenantActive(String id, {required bool active}) async {
    _check();
    activations.add('$id:$active');
  }

  @override
  Future<PageResult<OwnerLead>> listLeads({
    LeadStatus? status,
    int page = 1,
  }) async {
    _check();
    final items = status == null
        ? leads
        : leads.where((lead) => lead.status == status).toList();
    return PageResult(
      items: items,
      total: total ?? items.length,
      page: page,
      limit: 20,
    );
  }

  @override
  Future<OwnerLead> updateLeadStatus(String id, LeadStatus status) async {
    _check();
    statusChanges.add('$id:${status.value}');
    final lead = leads.firstWhere((item) => item.id == id);
    return OwnerLead(
      id: lead.id,
      clubName: lead.clubName,
      contactName: lead.contactName,
      email: lead.email,
      phone: lead.phone,
      status: status,
    );
  }

  @override
  Future<OwnerMetrics> getMetrics() async {
    _check();
    return metrics;
  }

  @override
  Future<PageResult<AuditEntry>> listAudit({int page = 1}) async {
    _check();
    return PageResult(
      items: audit,
      total: total ?? audit.length,
      page: page,
      limit: 20,
    );
  }
}
