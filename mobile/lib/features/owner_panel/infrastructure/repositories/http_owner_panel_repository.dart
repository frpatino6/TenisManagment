import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/services/http_client.dart';
import '../../domain/models/owner_models.dart';
import '../../domain/repositories/owner_panel_repository.dart';

class OwnerPanelException implements Exception {
  const OwnerPanelException(this.message);

  final String message;

  @override
  String toString() => message;
}

class HttpOwnerPanelRepository implements OwnerPanelRepository {
  HttpOwnerPanelRepository(
    this._httpClient, {
    Future<String?> Function()? tokenProvider,
  }) : _tokenProvider =
           tokenProvider ??
           (() async => FirebaseAuth.instance.currentUser?.getIdToken());

  final AppHttpClient _httpClient;
  final Future<String?> Function() _tokenProvider;

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await _tokenProvider();
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse(
    '${AppConfig.apiBaseUrl}/admin$path',
  ).replace(queryParameters: query == null || query.isEmpty ? null : query);

  Map<String, dynamic> _decode(String body, int statusCode, String action) {
    if (statusCode < 200 || statusCode >= 300) {
      throw OwnerPanelException('No se pudo $action ($statusCode)');
    }
    final decoded = json.decode(body);
    if (decoded is! Map<String, dynamic>) {
      throw OwnerPanelException('Respuesta inválida al $action');
    }
    return decoded;
  }

  Map<String, dynamic> _data(String body, int statusCode, String action) {
    final decoded = _decode(body, statusCode, action);
    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw OwnerPanelException('Respuesta inválida al $action');
    }
    return data;
  }

  @override
  Future<List<OwnerTenant>> listTenants({String? search}) async {
    final trimmed = search?.trim() ?? '';
    final response = await _httpClient.get(
      _uri('/tenants', trimmed.isEmpty ? null : {'search': trimmed}),
      headers: await _headers(),
    );
    final decoded = _decode(
      response.body,
      response.statusCode,
      'cargar clubes',
    );
    final tenants = decoded['tenants'];
    if (tenants is! List) return [];
    return tenants
        .whereType<Map<String, dynamic>>()
        .map(OwnerTenant.fromJson)
        .toList();
  }

  @override
  Future<void> setTenantActive(String id, {required bool active}) async {
    final response = await _httpClient.patch(
      _uri('/tenants/$id/${active ? 'activate' : 'deactivate'}'),
      headers: await _headers(),
    );
    _decode(
      response.body,
      response.statusCode,
      active ? 'activar el club' : 'desactivar el club',
    );
  }

  @override
  Future<PageResult<OwnerLead>> listLeads({
    LeadStatus? status,
    int page = 1,
  }) async {
    final response = await _httpClient.get(
      _uri('/leads', {
        if (status != null) 'status': status.value,
        'page': '$page',
      }),
      headers: await _headers(),
    );
    return PageResult.fromJson(
      _data(response.body, response.statusCode, 'cargar prospectos'),
      OwnerLead.fromJson,
    );
  }

  @override
  Future<OwnerLead> updateLeadStatus(String id, LeadStatus status) async {
    final response = await _httpClient.patch(
      _uri('/leads/$id/status'),
      headers: await _headers(json: true),
      body: json.encode({'status': status.value}),
    );
    return OwnerLead.fromJson(
      _data(response.body, response.statusCode, 'actualizar el prospecto'),
    );
  }

  @override
  Future<OwnerMetrics> getMetrics() async {
    final response = await _httpClient.get(
      _uri('/metrics'),
      headers: await _headers(),
    );
    final decoded = _decode(
      response.body,
      response.statusCode,
      'cargar métricas',
    );
    final data = decoded['data'];
    return OwnerMetrics.fromJson(data is Map<String, dynamic> ? data : decoded);
  }

  @override
  Future<PageResult<AuditEntry>> listAudit({int page = 1}) async {
    final response = await _httpClient.get(
      _uri('/audit', {'page': '$page'}),
      headers: await _headers(),
    );
    return PageResult.fromJson(
      _data(response.body, response.statusCode, 'cargar auditoría'),
      AuditEntry.fromJson,
    );
  }
}
