import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/tenant_provider.dart';
import '../providers/tenant_suspension_provider.dart';
import '../constants/timeouts.dart';
import '../exceptions/exceptions.dart';

/// HTTP Client wrapper that automatically adds X-Tenant-ID header
/// to all requests based on the current tenant configuration
///
/// Usage:
/// ```dart
/// final client = AppHttpClient(ref);
/// final response = await client.get(Uri.parse('https://api.example.com/data'));
/// ```
class AppHttpClient {
  final Ref _ref;
  final http.Client _client;

  AppHttpClient(this._ref, {http.Client? client})
    : _client = client ?? http.Client();

  /// Get the current tenant ID from the provider
  /// Service is stateless, so we only use the provider
  String? _getTenantId() {
    try {
      // Get from provider (which loads from backend)
      final tenantId = _ref.read(currentTenantIdProvider);
      if (tenantId != null && tenantId.isNotEmpty) {
        return tenantId;
      }
      return null;
    } catch (e) {
      // Provider not available
      return null;
    }
  }

  /// Build headers with tenant ID if available
  Map<String, String> _buildHeaders(Map<String, String>? additionalHeaders) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      ...?additionalHeaders,
    };

    final tenantId = _getTenantId();
    if (tenantId != null && tenantId.isNotEmpty) {
      headers['X-Tenant-ID'] = tenantId;
    }

    return headers;
  }

  /// GET request with automatic X-Tenant-ID header and timeout
  Future<http.Response> get(
    Uri url, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    final response = await _client
        .get(url, headers: _buildHeaders(headers))
        .timeout(
          timeout ?? Timeouts.httpRequest,
          onTimeout: () {
            throw NetworkException.timeout();
          },
        );
    return _checkTenantSuspended(response);
  }

  /// POST request with automatic X-Tenant-ID header and timeout
  Future<http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    Duration? timeout,
  }) async {
    final response = await _client
        .post(
          url,
          headers: _buildHeaders(headers),
          body: body,
          encoding: encoding,
        )
        .timeout(
          timeout ?? Timeouts.httpRequest,
          onTimeout: () {
            throw NetworkException.timeout();
          },
        );
    return _checkTenantSuspended(response);
  }

  /// PUT request with automatic X-Tenant-ID header and timeout
  Future<http.Response> put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    Duration? timeout,
  }) async {
    final response = await _client
        .put(
          url,
          headers: _buildHeaders(headers),
          body: body,
          encoding: encoding,
        )
        .timeout(
          timeout ?? Timeouts.httpRequest,
          onTimeout: () {
            throw NetworkException.timeout();
          },
        );
    return _checkTenantSuspended(response);
  }

  /// PATCH request with automatic X-Tenant-ID header and timeout
  Future<http.Response> patch(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    Duration? timeout,
  }) async {
    final response = await _client
        .patch(
          url,
          headers: _buildHeaders(headers),
          body: body,
          encoding: encoding,
        )
        .timeout(
          timeout ?? Timeouts.httpRequest,
          onTimeout: () {
            throw NetworkException.timeout();
          },
        );
    return _checkTenantSuspended(response);
  }

  /// DELETE request with automatic X-Tenant-ID header and timeout
  Future<http.Response> delete(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    Duration? timeout,
  }) async {
    final response = await _client
        .delete(
          url,
          headers: _buildHeaders(headers),
          body: body,
          encoding: encoding,
        )
        .timeout(
          timeout ?? Timeouts.httpRequest,
          onTimeout: () {
            throw NetworkException.timeout();
          },
        );
    return _checkTenantSuspended(response);
  }

  /// HEAD request with automatic X-Tenant-ID header and timeout
  Future<http.Response> head(
    Uri url, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    final response = await _client
        .head(url, headers: _buildHeaders(headers))
        .timeout(
          timeout ?? Timeouts.httpRequest,
          onTimeout: () {
            throw NetworkException.timeout();
          },
        );
    return _checkTenantSuspended(response);
  }

  http.Response _checkTenantSuspended(http.Response response) {
    if (response.statusCode != 403) {
      return response;
    }

    final exception = TenantSuspendedException.tryFromResponseBody(
      response.body,
    );
    if (exception == null) {
      return response;
    }

    _ref.read(tenantSuspendedProvider.notifier).show(exception.message);
    throw exception;
  }
}

/// Provider for AppHttpClient
/// Usage in services:
/// ```dart
/// final httpClient = ref.read(appHttpClientProvider);
/// final response = await httpClient.get(Uri.parse('...'));
/// ```
final appHttpClientProvider = Provider<AppHttpClient>((ref) {
  return AppHttpClient(ref);
});
