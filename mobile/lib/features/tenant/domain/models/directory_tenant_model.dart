class DirectoryTenant {
  final String id;
  final String name;
  final String? logo;

  const DirectoryTenant({required this.id, required this.name, this.logo});

  factory DirectoryTenant.fromJson(Map<String, dynamic> json) {
    return DirectoryTenant(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      logo: json['logo'] as String?,
    );
  }
}

class JoinTenantException implements Exception {
  final String message;
  final int statusCode;

  const JoinTenantException(this.message, this.statusCode);

  @override
  String toString() => message;
}
