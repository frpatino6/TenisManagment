import '../models/owner_models.dart';

abstract class OwnerPanelRepository {
  Future<List<OwnerTenant>> listTenants({String? search});

  Future<void> setTenantActive(String id, {required bool active});

  Future<PageResult<OwnerLead>> listLeads({LeadStatus? status, int page = 1});

  Future<OwnerLead> updateLeadStatus(String id, LeadStatus status);

  Future<OwnerMetrics> getMetrics();

  Future<PageResult<AuditEntry>> listAudit({int page = 1});
}
