enum LeadStatus {
  nuevo('nuevo', 'Nuevo'),
  contactado('contactado', 'Contactado'),
  descartado('descartado', 'Descartado');

  const LeadStatus(this.value, this.label);

  final String value;
  final String label;

  static LeadStatus fromValue(String? value) => LeadStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => LeadStatus.nuevo,
  );
}

DateTime? _parseDate(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

num _parseNum(Object? value) => value is num ? value : 0;

class OwnerTenant {
  const OwnerTenant({
    required this.id,
    required this.name,
    required this.isActive,
    this.createdAt,
  });

  final String id;
  final String name;
  final bool isActive;
  final DateTime? createdAt;

  factory OwnerTenant.fromJson(Map<String, dynamic> json) => OwnerTenant(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    isActive: json['isActive'] as bool? ?? false,
    createdAt: _parseDate(json['createdAt']),
  );

  OwnerTenant copyWith({bool? isActive}) => OwnerTenant(
    id: id,
    name: name,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
  );
}

class OwnerLead {
  const OwnerLead({
    required this.id,
    required this.clubName,
    required this.contactName,
    required this.email,
    required this.phone,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String clubName;
  final String contactName;
  final String email;
  final String phone;
  final LeadStatus status;
  final DateTime? createdAt;

  factory OwnerLead.fromJson(Map<String, dynamic> json) => OwnerLead(
    id: json['id'] as String? ?? '',
    clubName: json['clubName'] as String? ?? '',
    contactName: json['contactName'] as String? ?? '',
    email: json['email'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    status: LeadStatus.fromValue(json['status'] as String?),
    createdAt: _parseDate(json['createdAt']),
  );
}

class OwnerMetrics {
  const OwnerMetrics({
    required this.collected,
    required this.pending,
    required this.totalTenants,
    required this.activeTenants,
  });

  final num collected;
  final num pending;
  final int totalTenants;
  final int activeTenants;

  factory OwnerMetrics.fromJson(Map<String, dynamic> json) {
    final tenants = json['tenants'];
    final tenantMap = tenants is Map<String, dynamic>
        ? tenants
        : <String, dynamic>{};
    return OwnerMetrics(
      collected: _parseNum(json['collected']),
      pending: _parseNum(json['pending']),
      totalTenants: _parseNum(tenantMap['total']).toInt(),
      activeTenants: _parseNum(tenantMap['active']).toInt(),
    );
  }
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.targetId,
    required this.targetName,
    this.createdAt,
  });

  final String id;
  final String action;
  final String targetId;
  final String? targetName;
  final DateTime? createdAt;

  String get actionLabel => switch (action) {
    'tenant.activated' => 'Club activado',
    'tenant.deactivated' => 'Club desactivado',
    _ => action,
  };

  factory AuditEntry.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'];
    return AuditEntry(
      id: json['id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      targetId: json['targetId'] as String? ?? '',
      targetName: meta is Map<String, dynamic> ? meta['name'] as String? : null,
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

class PageResult<T> {
  const PageResult({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<T> items;
  final int total;
  final int page;
  final int limit;

  bool get hasMore => page * limit < total;

  factory PageResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) parse,
  ) {
    final items = json['items'];
    return PageResult(
      items: items is List
          ? items.whereType<Map<String, dynamic>>().map(parse).toList()
          : <T>[],
      total: _parseNum(json['total']).toInt(),
      page: _parseNum(json['page']).toInt(),
      limit: _parseNum(json['limit']).toInt(),
    );
  }
}
