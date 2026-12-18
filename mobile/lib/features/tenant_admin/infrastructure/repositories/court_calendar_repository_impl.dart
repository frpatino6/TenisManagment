import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/services/http_client.dart';
import '../../domain/models/court_calendar_model.dart';
import '../../domain/repositories/court_calendar_repository.dart';

class CourtCalendarRepositoryImpl implements CourtCalendarRepository {
  final FirebaseAuth _auth;
  final String _baseUrl = AppConfig.apiBaseUrl;
  final AppHttpClient _httpClient;

  CourtCalendarRepositoryImpl({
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
    final message = _decode(body)['message']?.toString();
    if (status == 401 || status == 403) {
      throw AuthException.tokenExpired();
    }
    if (status == 404) {
      throw TenantException.notFound();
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
  Future<CourtCalendarModel> getCalendar(String date) {
    return _guard(() async {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse(
        '$_baseUrl/tenant/courts/calendar',
      ).replace(queryParameters: {'date': date});
      final response = await _httpClient.get(
        uri,
        headers: headers,
        timeout: Timeouts.httpRequest,
      );
      if (response.statusCode != 200) {
        _throwForStatus(response.statusCode, response.body);
      }
      final data = _decode(response.body)['data'];
      return CourtCalendarModel.fromJson(
        data is Map<String, dynamic> ? data : <String, dynamic>{},
      );
    });
  }
}
