import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/services/http_client.dart';
import '../../domain/exceptions/court_exceptions.dart';
import '../../domain/models/court_block_model.dart';
import '../../domain/repositories/court_block_repository.dart';

class CourtBlockRepositoryImpl implements CourtBlockRepository {
  final FirebaseAuth _auth;
  final String _baseUrl = AppConfig.apiBaseUrl;
  final AppHttpClient _httpClient;

  CourtBlockRepositoryImpl({
    required AppHttpClient httpClient,
    FirebaseAuth? auth,
  }) : _httpClient = httpClient,
       _auth = auth ?? FirebaseAuth.instance;

  Future<Map<String, String>> _getAuthHeaders() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw AuthException.notAuthenticated();
    }
    final idToken = await user.getIdToken(true);
    if (idToken == null) {
      throw AuthException.tokenExpired();
    }
    return {
      'Authorization': 'Bearer $idToken',
      'Content-Type': 'application/json',
    };
  }

  Map<String, dynamic> _decode(String body) {
    if (body.isEmpty) return <String, dynamic>{};
    final decoded = json.decode(body);
    return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
  }

  Never _throwForStatus(int status, String body) {
    final payload = _decode(body);
    final message = payload['message']?.toString();
    if (status == 401 || status == 403) {
      throw AuthException.tokenExpired();
    }
    if (status == 404) {
      throw TenantException.notFound();
    }
    if (status == 409) {
      final data = payload['data'];
      final rawConflicts = data is Map<String, dynamic>
          ? data['conflicts']
          : null;
      final conflicts = rawConflicts is List
          ? rawConflicts
                .whereType<Map<String, dynamic>>()
                .map(BlockConflictModel.fromJson)
                .toList()
          : <BlockConflictModel>[];
      throw CourtBlockConflictException(
        message ?? 'Hay reservas en el rango seleccionado',
        conflicts,
      );
    }
    throw NetworkException.serverError(
      statusCode: status,
      message: status == 400 ? message : null,
    );
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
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
  Future<List<CourtBlockModel>> getBlocks({
    required String courtId,
    required DateTime from,
    DateTime? to,
  }) {
    return _guard(() async {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/courts/$courtId/blocks').replace(
        queryParameters: {
          'from': from.toIso8601String(),
          if (to != null) 'to': to.toIso8601String(),
        },
      );
      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );
      if (response.statusCode != 200) {
        _throwForStatus(response.statusCode, response.body);
      }
      final data = _decode(response.body)['data'];
      final list = data is List ? data : <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(CourtBlockModel.fromJson)
          .toList();
    });
  }

  @override
  Future<CourtBlockModel> createBlock({
    required String courtId,
    required DateTime startTime,
    required DateTime endTime,
    required String reason,
  }) {
    return _guard(() async {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/courts/$courtId/blocks');
      final response = await _httpClient.post(
        uri,
        headers: headers,
        body: json.encode({
          'startTime': startTime.toIso8601String(),
          'endTime': endTime.toIso8601String(),
          'reason': reason,
        }),
        timeout: Timeouts.httpRequest,
      );
      if (response.statusCode != 201 && response.statusCode != 200) {
        _throwForStatus(response.statusCode, response.body);
      }
      final data = _decode(response.body)['data'];
      return CourtBlockModel.fromJson(
        data is Map<String, dynamic> ? data : <String, dynamic>{},
      );
    });
  }

  @override
  Future<void> deleteBlock({required String courtId, required String blockId}) {
    return _guard(() async {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$_baseUrl/tenant/courts/$courtId/blocks/$blockId');
      final response = await _httpClient.delete(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );
      if (response.statusCode != 200 && response.statusCode != 204) {
        _throwForStatus(response.statusCode, response.body);
      }
    });
  }
}
