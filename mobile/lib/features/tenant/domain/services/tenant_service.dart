import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/services/http_client.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../models/directory_tenant_model.dart';
import '../models/tenant_model.dart';

/// Service for managing tenant (center) operations
class TenantService {
  String get _baseUrl => AppConfig.apiBaseUrl;
  final FirebaseAuth _auth;
  final AppHttpClient _http;

  TenantService(this._http, {FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  /// Get all available active tenants for selection
  /// Returns all active tenants that can be selected
  /// Uses public endpoint if user is not authenticated (for registration)
  Future<List<TenantModel>> getAvailableTenants() async {
    try {
      final user = _auth.currentUser;

      // If user is not authenticated, use public endpoint (for registration)
      if (user == null) {
        final response = await _http.get(
          Uri.parse('$_baseUrl/config/tenants/public'),
          headers: {'Content-Type': 'application/json'},
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body) as Map<String, dynamic>;
          final items = data['items'] as List<dynamic>? ?? [];

          return items
              .map((item) => TenantModel.fromJson(item as Map<String, dynamic>))
              .toList();
        } else {
          throw NetworkException.serverError(
            message: 'Error al obtener centros disponibles',
            statusCode: response.statusCode,
          );
        }
      }

      // If user is authenticated, use endpoint with authentication
      final idToken = await user.getIdToken(true);
      if (idToken == null) {
        throw AuthException.tokenExpired(
          message: 'No se pudo obtener el token de autenticación',
        );
      }

      final response = await _http.get(
        Uri.parse('$_baseUrl/student-dashboard/tenants/available'),
        headers: {'Authorization': 'Bearer $idToken'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];

        return items
            .map((item) => TenantModel.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception(
          'Error al obtener centros disponibles: ${response.statusCode}',
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Get list of tenants for the current user
  /// For students: returns tenants where they have bookings
  /// For professors: returns tenants where they work
  Future<List<TenantModel>> getMyTenants() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw AuthException.notAuthenticated();
      }

      final idToken = await user.getIdToken(true);
      if (idToken == null) {
        throw AuthException.tokenExpired(
          message: 'No se pudo obtener el token de autenticación',
        );
      }

      // Determine user role from token or user info
      // For now, we'll try both endpoints and see which one works
      // In a real scenario, we'd know the role from the user model

      // Try student endpoint first (most common)
      try {
        final response = await _http.get(
          Uri.parse('$_baseUrl/student-dashboard/tenants'),
          headers: {'Authorization': 'Bearer $idToken'},
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body) as Map<String, dynamic>;
          final items = data['items'] as List<dynamic>? ?? [];

          return items
              .map((item) => TenantModel.fromJson(item as Map<String, dynamic>))
              .toList();
        } else if (response.statusCode == 404) {
          // User might be a professor, try professor endpoint
          final profResponse = await _http.get(
            Uri.parse('$_baseUrl/professor-dashboard/tenants'),
            headers: {'Authorization': 'Bearer $idToken'},
          );

          if (profResponse.statusCode == 200) {
            final data = json.decode(profResponse.body) as Map<String, dynamic>;
            final items = data['items'] as List<dynamic>? ?? [];

            return items
                .map(
                  (item) => TenantModel.fromJson(item as Map<String, dynamic>),
                )
                .toList();
          }
        }

        if (response.statusCode == 401 || response.statusCode == 403) {
          throw AuthException.tokenExpired();
        } else {
          throw NetworkException.serverError(
            message: 'Error al obtener centros',
            statusCode: response.statusCode,
          );
        }
      } catch (e) {
        // If student endpoint fails, try professor endpoint
        try {
          final profResponse = await _http.get(
            Uri.parse('$_baseUrl/professor-dashboard/tenants'),
            headers: {'Authorization': 'Bearer $idToken'},
          );

          if (profResponse.statusCode == 200) {
            final data = json.decode(profResponse.body) as Map<String, dynamic>;
            final items = data['items'] as List<dynamic>? ?? [];

            return items
                .map(
                  (item) => TenantModel.fromJson(item as Map<String, dynamic>),
                )
                .toList();
          }
        } catch (_) {
          // Ignore and throw original error
        }

        rethrow;
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Une al alumno al club del [code] que comparte el administrador.
  /// Devuelve el id del club, o `null` si el código no es válido.
  Future<String?> joinTenantByCode(String code) async {
    final idToken = await _auth.currentUser?.getIdToken(true);
    if (idToken == null) {
      throw AuthException.notAuthenticated();
    }

    final response = await _http.post(
      Uri.parse('$_baseUrl/student-dashboard/tenants/join'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
      body: json.encode({'code': code}),
    );

    if (response.statusCode == 403) return null;
    if (response.statusCode == 429) {
      throw NetworkException.serverError(
        message: 'Demasiados intentos. Espera 15 minutos.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode != 200) {
      throw NetworkException.serverError(
        message: 'Error al unirse al centro',
        statusCode: response.statusCode,
      );
    }

    final data = json.decode(response.body) as Map<String, dynamic>;
    return (data['data'] as Map<String, dynamic>)['id'] as String;
  }

  Future<Map<String, String>> _authHeaders() async {
    final idToken = await _auth.currentUser?.getIdToken(true);
    if (idToken == null) {
      throw AuthException.notAuthenticated();
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };
  }

  Future<List<DirectoryTenant>> getDirectory() async {
    final response = await _http.get(
      Uri.parse('$_baseUrl/student-dashboard/tenants/directory'),
      headers: await _authHeaders(),
    );
    if (response.statusCode != 200) {
      throw NetworkException.serverError(
        message: 'Error al obtener el directorio de clubes',
        statusCode: response.statusCode,
      );
    }
    final data = json.decode(response.body) as Map<String, dynamic>;
    return (data['data'] as List<dynamic>? ?? [])
        .map((item) => DirectoryTenant.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<String> joinTenant(String tenantId) async {
    final response = await _http.post(
      Uri.parse('$_baseUrl/student-dashboard/tenants/$tenantId/join'),
      headers: await _authHeaders(),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      return (data['data'] as Map<String, dynamic>)['tenantId'] as String;
    }
    final message = switch (response.statusCode) {
      404 => 'Este club ya no está disponible',
      429 => 'Demasiadas peticiones. Inténtalo de nuevo más tarde',
      _ => 'No se pudo unir al club',
    };
    throw JoinTenantException(message, response.statusCode);
  }
}

/// Provider for TenantService (domain service)
final tenantDomainServiceProvider = Provider<TenantService>((ref) {
  return TenantService(ref.watch(appHttpClientProvider));
});
