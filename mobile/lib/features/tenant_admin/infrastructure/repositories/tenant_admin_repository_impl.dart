import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/services/http_client.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../balance/domain/models/balance_movement_model.dart';
import '../../domain/repositories/tenant_admin_repository.dart';
import '../../domain/models/day_summary_model.dart';
import '../../domain/models/tenant_metrics_model.dart';
import '../../domain/models/tenant_config_model.dart';
import '../../domain/models/tenant_professor_model.dart';
import '../../domain/exceptions/court_exceptions.dart';
import '../../domain/models/tenant_court_model.dart';
import '../../domain/models/tenant_booking_model.dart';
import '../../domain/models/booking_stats_model.dart';
import '../../domain/models/tenant_student_model.dart';
import '../../domain/models/tenant_payment_model.dart';
import '../../domain/models/tenant_debt_report_model.dart';
import '../../domain/models/tenant_payment_settings_model.dart';
import '../../domain/models/onboarding_status_model.dart';

/// Infrastructure implementation of [TenantAdminRepository]
///
/// Handles all HTTP communication, authentication, and data parsing.
/// This is where all "dirty" infrastructure concerns live.
class TenantAdminRepositoryImpl implements TenantAdminRepository {
  final FirebaseAuth _auth;
  final String _baseUrl = AppConfig.apiBaseUrl;
  final AppHttpClient _httpClient;

  TenantAdminRepositoryImpl({
    required AppHttpClient httpClient,
    FirebaseAuth? auth,
  }) : _httpClient = httpClient,
       _auth = auth ?? FirebaseAuth.instance;

  /// Get authorization headers
  Future<Map<String, String>> _getAuthHeaders() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw AuthException.notAuthenticated();
    }

    final idToken = await user.getIdToken(true);
    if (idToken == null) {
      throw AuthException.tokenExpired();
    }

    return {'Authorization': 'Bearer $idToken'};
  }

  @override
  Future<TenantDebtReportModel> getDebtReport({String? search}) async {
    try {
      final headers = await _getAuthHeaders();
      final queryParams = <String, String>{};
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final uri = Uri.parse(
        '$_baseUrl/tenant/reports/debts',
      ).replace(queryParameters: queryParams);

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantDebtReportModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error al obtener reporte de deudas',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      throw NetworkException.serverError(
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<String> getJoinCode() => _requestJoinCode(regenerate: false);

  @override
  Future<String> regenerateJoinCode() => _requestJoinCode(regenerate: true);

  Future<String> _requestJoinCode({required bool regenerate}) async {
    final headers = await _getAuthHeaders();
    final response = regenerate
        ? await _httpClient.post(
            Uri.parse('$_baseUrl/tenant/join-code/regenerate'),
            headers: headers,
          )
        : await _httpClient.get(
            Uri.parse('$_baseUrl/tenant/join-code'),
            headers: headers,
          );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw AuthException.tokenExpired();
    }
    if (response.statusCode != 200) {
      throw NetworkException.serverError(
        statusCode: response.statusCode,
        message: 'Error al obtener el código del club',
      );
    }

    final data = json.decode(response.body) as Map<String, dynamic>;
    return (data['data'] as Map<String, dynamic>)['code'] as String;
  }

  @override
  Future<bool> setListedInDirectory(bool listed) async {
    final headers = await _getAuthHeaders();
    final response = await _httpClient.patch(
      Uri.parse('$_baseUrl/tenant/directory-listing'),
      headers: {...headers, 'Content-Type': 'application/json'},
      body: json.encode({'listedInDirectory': listed}),
    );
    _ensureOk(response.statusCode, 'Error al actualizar la visibilidad');
    final data = json.decode(response.body) as Map<String, dynamic>;
    return (data['data'] as Map<String, dynamic>)['listedInDirectory'] as bool;
  }

  void _ensureOk(int statusCode, String message) {
    if (statusCode == 401 || statusCode == 403) {
      throw AuthException.tokenExpired();
    }
    if (statusCode != 200) {
      throw NetworkException.serverError(
        statusCode: statusCode,
        message: message,
      );
    }
  }

  @override
  Future<TenantMetricsModel> getMetrics() async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/metrics');

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantMetricsModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<DaySummaryModel> getDaySummary() async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/reports/day-summary');

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return DaySummaryModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantConfigModel> getTenantInfo() async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/me');

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantConfigModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantPaymentsResponse> getPayments({
    int page = 1,
    int limit = 20,
    DateTime? from,
    DateTime? to,
    String? status,
    String? gateway,
    String? paymentMethodType,
    String? channel,
    String? search,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };
      if (from != null) {
        queryParams['from'] = from.toIso8601String();
      }
      if (to != null) {
        queryParams['to'] = to.toIso8601String();
      }
      if (status != null) {
        queryParams['status'] = status;
      }
      if (gateway != null) {
        queryParams['gateway'] = gateway;
      }
      if (paymentMethodType != null) {
        queryParams['paymentMethodType'] = paymentMethodType;
      }
      if (channel != null) {
        queryParams['channel'] = channel;
      }
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final uri = Uri.parse(
        '$_baseUrl/tenant/payments',
      ).replace(queryParameters: queryParams);

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantPaymentsResponse.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantConfigModel> updateTenantConfig({
    String? name,
    String? slug,
    String? domain,
    TenantConfigData? config,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/me');

      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (slug != null) body['slug'] = slug;
      if (domain != null) body['domain'] = domain;
      if (config != null) body['config'] = config.toJson();

      final response = await _httpClient.put(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantConfigModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode == 409) {
        throw ValidationException(
          'El slug o dominio ya está en uso',
          code: 'DUPLICATE_SLUG_OR_DOMAIN',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantConfigModel> updateOperatingHours({
    required List<Map<String, dynamic>> schedule,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/operating-hours');

      final body = <String, dynamic>{'schedule': schedule};

      final bodyJson = json.encode(body);

      final response = await _httpClient.put(
        uri,
        headers: headers,
        body: bodyJson,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantConfigModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['error']?.toString() ?? 'Datos inválidos',
          code: 'INVALID_OPERATING_HOURS',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<List<TenantProfessorModel>> getProfessors() async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/professors');

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final professorsList = data['professors'] as List<dynamic>? ?? [];
        return professorsList
            .map(
              (item) =>
                  TenantProfessorModel.fromJson(item as Map<String, dynamic>),
            )
            .toList();
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> inviteProfessor({
    required String email,
    Map<String, dynamic>? pricing,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/professors/invite');

      final body = <String, dynamic>{'email': email};
      if (pricing != null) {
        body['pricing'] = pricing;
      }

      final response = await _httpClient.post(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 201) {
        return;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['error']?.toString() ?? 'Profesor no encontrado',
          code: 'PROFESSOR_NOT_FOUND',
        );
      } else if (response.statusCode == 409) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['error']?.toString() ?? 'El profesor ya está activo',
          code: 'PROFESSOR_ALREADY_ACTIVE',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        final errorData = json.decode(response.body);
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: errorData['error']?.toString() ?? 'Error inesperado',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> activateProfessor(String professorId) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse(
        '$_baseUrl/tenant/professors/$professorId/activate',
      );

      final response = await _httpClient.patch(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['error']?.toString() ?? 'Profesor no encontrado',
          code: 'PROFESSOR_NOT_FOUND',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> deactivateProfessor(String professorId) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse(
        '$_baseUrl/tenant/professors/$professorId/deactivate',
      );

      final response = await _httpClient.patch(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['error']?.toString() ?? 'Profesor no encontrado',
          code: 'PROFESSOR_NOT_FOUND',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantProfessorModel> updateProfessor({
    required String professorId,
    String? name,
    String? phone,
    double? hourlyRate,
    List<String>? specialties,
    Map<String, dynamic>? pricing,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/professors/$professorId');

      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (phone != null) body['phone'] = phone;
      if (hourlyRate != null) body['hourlyRate'] = hourlyRate;
      if (specialties != null) body['specialties'] = specialties;
      if (pricing != null) body['pricing'] = pricing;

      final response = await _httpClient.put(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantProfessorModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['error']?.toString() ?? 'Datos inválidos',
          code: 'INVALID_DATA',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<List<TenantCourtModel>> getCourts() async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/courts');

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final List<dynamic> courtsJson = data['courts'] as List<dynamic>;
        return courtsJson
            .map(
              (json) => TenantCourtModel.fromJson(json as Map<String, dynamic>),
            )
            .toList();
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantCourtModel> createCourt({
    required String name,
    required String type,
    required double price,
    String? description,
    List<String>? features,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/courts');

      final body = <String, dynamic>{
        'name': name,
        'type': type,
        'price': price,
      };
      if (description != null) body['description'] = description;
      if (features != null) body['features'] = features;

      final response = await _httpClient.post(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantCourtModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode == 400 || response.statusCode == 409) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['error']?.toString() ?? 'Error al crear cancha',
          code: 'CREATE_COURT_ERROR',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantCourtModel> updateCourt({
    required String courtId,
    String? name,
    String? type,
    double? price,
    String? description,
    List<String>? features,
    bool? isActive,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/courts/$courtId');

      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (type != null) body['type'] = type;
      if (price != null) body['price'] = price;
      if (description != null) body['description'] = description;
      if (features != null) body['features'] = features;
      if (isActive != null) body['isActive'] = isActive;

      final response = await _httpClient.put(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantCourtModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> deleteCourt(String courtId) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/courts/$courtId');

      final response = await _httpClient.delete(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode == 409) {
        final payload = json.decode(response.body);
        final message = payload is Map<String, dynamic>
            ? payload['message']?.toString()
            : null;
        throw CourtHasFutureBookingsException(
          message ??
              'La cancha tiene reservas futuras; desactívala en su lugar',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<Map<String, dynamic>> getBookings({
    String? status,
    DateTime? from,
    DateTime? to,
    String? courtId,
    String? professorId,
    String? studentId,
    String? search,
    String? serviceType,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final headers = await _getAuthHeaders();

      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (status != null) queryParams['status'] = status;
      if (from != null) queryParams['from'] = from.toIso8601String();
      if (to != null) queryParams['to'] = to.toIso8601String();
      if (courtId != null) queryParams['courtId'] = courtId;
      if (professorId != null) queryParams['professorId'] = professorId;
      if (studentId != null) queryParams['studentId'] = studentId;
      if (search != null) queryParams['search'] = search;
      if (serviceType != null) queryParams['serviceType'] = serviceType;

      final uri = Uri.parse(
        '$_baseUrl/tenant/bookings',
      ).replace(queryParameters: queryParams);

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final bookingsList = data['bookings'] as List<dynamic>? ?? [];
        final paginationData = data['pagination'] as Map<String, dynamic>;

        return {
          'bookings': bookingsList
              .map(
                (item) =>
                    TenantBookingModel.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
          'pagination': BookingPagination.fromJson(paginationData),
        };
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<Map<String, List<Map<String, dynamic>>>> getBookingCalendar({
    required DateTime from,
    required DateTime to,
    String? courtId,
  }) async {
    try {
      final headers = await _getAuthHeaders();

      final queryParams = <String, String>{
        'from': from.toIso8601String(),
        'to': to.toIso8601String(),
      };

      if (courtId != null) queryParams['courtId'] = courtId;

      final uri = Uri.parse(
        '$_baseUrl/tenant/bookings/calendar',
      ).replace(queryParameters: queryParams);

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final calendar = data['calendar'] as Map<String, dynamic>;

        return calendar.map(
          (key, value) => MapEntry(
            key,
            (value as List<dynamic>)
                .map((item) => item as Map<String, dynamic>)
                .toList(),
          ),
        );
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 400) {
        throw ValidationException(
          'Parámetros inválidos',
          code: 'INVALID_PARAMS',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantBookingModel> getBookingDetails(String bookingId) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/bookings/$bookingId');

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantBookingModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw ValidationException(
          'Reserva no encontrada',
          code: 'BOOKING_NOT_FOUND',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> cancelBooking(String bookingId, {String? reason}) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/bookings/$bookingId/cancel');

      final body = <String, dynamic>{};
      if (reason != null) body['reason'] = reason;

      final response = await _httpClient.patch(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw ValidationException(
          'Reserva no encontrada',
          code: 'BOOKING_NOT_FOUND',
        );
      } else if (response.statusCode == 400 || response.statusCode == 409) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['message']?.toString() ??
              errorData['error']?.toString() ??
              'No se puede cancelar la reserva',
          code: 'CANNOT_CANCEL',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> confirmBooking(
    String bookingId, {
    String? paymentStatus,
    String? method,
    String? note,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/bookings/$bookingId/confirm');

      final body = <String, dynamic>{};
      if (paymentStatus != null) body['paymentStatus'] = paymentStatus;
      if (method != null) body['method'] = method;
      if (note != null) body['note'] = note;

      final response = await _httpClient.patch(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw ValidationException(
          'Reserva no encontrada',
          code: 'BOOKING_NOT_FOUND',
        );
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          (errorData['message'] ?? errorData['error'])?.toString() ??
              'No se puede confirmar la reserva',
          code: 'CANNOT_CONFIRM',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<void> rescheduleBooking(
    String bookingId, {
    required DateTime startTime,
    required DateTime endTime,
    String? courtId,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/bookings/$bookingId/reschedule');

      final startUtc = DateTime.utc(
        startTime.year,
        startTime.month,
        startTime.day,
        startTime.hour,
        startTime.minute,
      );
      final endUtc = DateTime.utc(
        endTime.year,
        endTime.month,
        endTime.day,
        endTime.hour,
        endTime.minute,
      );
      final body = <String, dynamic>{
        'startTime': startUtc.toIso8601String(),
        'endTime': endUtc.toIso8601String(),
        if (courtId != null) 'courtId': courtId,
      };

      final response = await _httpClient.patch(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw ValidationException(
          'Reserva no encontrada',
          code: 'BOOKING_NOT_FOUND',
        );
      } else if (response.statusCode == 409) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['error']?.toString() ?? 'El horario ya está ocupado',
          code: 'BOOKING_CONFLICT',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        final errorData = json.decode(response.body);
        throw ValidationException(
          errorData['error']?.toString() ?? 'Error al reprogramar',
          code: 'RESCHEDULE_FAILED',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<BookingStatsModel> getBookingStats({
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final headers = await _getAuthHeaders();

      final queryParams = <String, String>{};
      if (from != null) queryParams['from'] = from.toIso8601String();
      if (to != null) queryParams['to'] = to.toIso8601String();

      final uri = Uri.parse(
        '$_baseUrl/tenant/bookings/stats',
      ).replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return BookingStatsModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantStudentsResponse> getStudents({
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final headers = await _getAuthHeaders();

      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (search != null && search.isNotEmpty) queryParams['search'] = search;

      final uri = Uri.parse(
        '$_baseUrl/tenant/students',
      ).replace(queryParameters: queryParams);

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantStudentsResponse.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantStudentDetailsModel> getStudentDetails(String studentId) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/students/$studentId');

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return TenantStudentDetailsModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw ValidationException(
          'Estudiante no encontrado en este centro',
          code: 'STUDENT_NOT_FOUND',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<double> updateStudentBalance(
    String studentId, {
    required double amount,
    required String type,
    required String reason,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/students/$studentId/balance');

      final body = <String, dynamic>{
        'amount': amount,
        'type': type,
        'reason': reason,
      };

      final response = await _httpClient.patch(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return (data['newBalance'] as num).toDouble();
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw ValidationException(
          'Estudiante no encontrado',
          code: 'STUDENT_NOT_FOUND',
        );
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          (errorData['message'] ?? errorData['error'])?.toString() ??
              'Error al actualizar balance',
          code: 'BALANCE_UPDATE_ERROR',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<BalanceMovementPage> getStudentBalanceMovements(
    String studentId, {
    int page = 1,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse(
        '$_baseUrl/tenant/students/$studentId/balance-movements',
      ).replace(queryParameters: {'page': '$page'});

      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return BalanceMovementPage.fromResponse(
          json.decode(response.body) as Map<String, dynamic>,
        );
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw ValidationException(
          'Estudiante no encontrado',
          code: 'STUDENT_NOT_FOUND',
        );
      } else {
        throw NetworkException.serverError(statusCode: response.statusCode);
      }
    } on AppException {
      rethrow;
    } catch (e) {
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: $e',
      );
    }
  }

  @override
  Future<void> confirmPayment(
    String paymentId, {
    required String method,
    String? note,
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/payments/$paymentId/confirm');

      final response = await _httpClient.patch(
        uri,
        headers: headers,
        body: json.encode({'method': method, 'note': ?note}),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw DomainException.notFound(resource: 'Pago');
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          (errorData['message'] ?? errorData['error'])?.toString() ??
              'Error al confirmar pago',
          code: 'PAYMENT_CONFIRM_ERROR',
        );
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error al confirmar pago: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantBookingModel> createBooking({
    required String courtId,
    required String studentId,
    required DateTime startTime,
    required DateTime endTime,
    required String paymentStatus,
    required String paymentMethod,
    required double price,
    String serviceType = 'court_rental',
  }) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/student-dashboard/book-court');

      final startUtc = DateTime.utc(
        startTime.year,
        startTime.month,
        startTime.day,
        startTime.hour,
        startTime.minute,
      );
      final endUtc = DateTime.utc(
        endTime.year,
        endTime.month,
        endTime.day,
        endTime.hour,
        endTime.minute,
      );
      final body = <String, dynamic>{
        'courtId': courtId,
        'studentId': studentId,
        'startTime': startUtc.toIso8601String(),
        'endTime': endUtc.toIso8601String(),
        'price': price,
      };

      final response = await _httpClient.post(
        uri,
        headers: headers,
        body: json.encode(body),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final bookingMap = <String, dynamic>{
          'id': data['id'] ?? data['_id'],
          'startTime': data['startTime'],
          'endTime': data['endTime'],
          'courtId': data['courtId'] != null
              ? {
                  '_id': data['courtId'],
                  'id': data['courtId'],
                  'name': '',
                  'type': 'tennis',
                }
              : null,
          'studentId': data['studentId'] != null
              ? {
                  '_id': data['studentId'],
                  'id': data['studentId'],
                  'name': '',
                  'email': '',
                }
              : null,
          'serviceType': data['serviceType'] ?? 'court_rental',
          'status': data['status'] ?? 'pending',
          'paymentStatus': paymentStatus,
          'price': data['price'],
          'createdAt': data['createdAt'],
          'updatedAt': data['updatedAt'] ?? data['createdAt'],
        };
        return TenantBookingModel.fromJson(bookingMap);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          (errorData['message'] ?? errorData['error'])?.toString() ??
              'Datos de reserva inválidos',
          code: 'INVALID_BOOKING_DATA',
        );
      } else if (response.statusCode == 409) {
        final errorData = json.decode(response.body);
        throw ValidationException(
          (errorData['message'] ?? errorData['error'])?.toString() ??
              'La franja está ocupada o bloqueada',
          code: 'BOOKING_CONFLICT',
        );
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error al crear reserva: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<OnboardingStatusModel> getOnboardingStatus() async {
    try {
      final headers = await _getAuthHeaders();
      final response = await _httpClient.get(
        Uri.parse('$_baseUrl/tenant/onboarding'),
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return OnboardingStatusModel.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException.tokenExpired();
      } else if (response.statusCode == 404) {
        throw TenantException.notFound();
      } else if (response.statusCode >= 500) {
        throw NetworkException.serverError(statusCode: response.statusCode);
      } else {
        throw NetworkException.serverError(
          statusCode: response.statusCode,
          message: 'Error inesperado: ${response.statusCode}',
        );
      }
    } on AppException {
      rethrow;
    } catch (e) {
      if (e is AppException) {
        rethrow;
      }
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantPaymentSettingsModel> getPaymentSettings() async {
    try {
      final headers = await _getAuthHeaders();
      final response = await _httpClient.get(
        Uri.parse('$_baseUrl/tenant/payment-settings'),
        headers: headers,
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return _parsePaymentSettings(response.body);
      }
      throw _paymentSettingsError(response.statusCode, response.body);
    } on AppException {
      rethrow;
    } catch (e) {
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  @override
  Future<TenantPaymentSettingsModel> updatePaymentSettings(
    TenantPaymentSettingsUpdate update,
  ) async {
    try {
      final headers = await _getAuthHeaders();
      final response = await _httpClient.put(
        Uri.parse('$_baseUrl/tenant/payment-settings'),
        headers: headers,
        body: json.encode(update.toJson()),
        timeout: Timeouts.httpRequest,
      );

      if (response.statusCode == 200) {
        return _parsePaymentSettings(response.body);
      }
      throw _paymentSettingsError(response.statusCode, response.body);
    } on AppException {
      rethrow;
    } catch (e) {
      throw NetworkException.serverError(
        statusCode: 0,
        message: 'Error desconocido: ${e.toString()}',
      );
    }
  }

  TenantPaymentSettingsModel _parsePaymentSettings(String body) {
    final decoded = json.decode(body) as Map<String, dynamic>;
    final payload = decoded['data'] is Map<String, dynamic>
        ? decoded['data'] as Map<String, dynamic>
        : decoded;
    return TenantPaymentSettingsModel.fromJson(payload);
  }

  AppException _paymentSettingsError(int statusCode, String body) {
    if (statusCode == 401 || statusCode == 403) {
      return AuthException.tokenExpired();
    }
    if (statusCode == 400) {
      return ValidationException(
        _extractErrorMessage(body) ??
            'Revisa las llaves de Wompi: el formato no es válido',
        code: 'INVALID_PAYMENT_SETTINGS',
      );
    }
    if (statusCode == 404) {
      return TenantException.notFound();
    }
    return NetworkException.serverError(
      statusCode: statusCode,
      message: 'Error al guardar la configuración de cobros',
    );
  }

  String? _extractErrorMessage(String body) {
    try {
      final decoded = json.decode(body);
      if (decoded is Map<String, dynamic>) {
        return (decoded['message'] ?? decoded['error'])?.toString();
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
