import 'dart:convert';

import 'app_exception.dart';
import 'domain_exception.dart';
import '../constants/error_messages.dart';

/// Exception thrown when the current club is temporarily suspended
class TenantSuspendedException extends DomainException {
  static const String errorCode = 'TENANT_SUSPENDED';

  const TenantSuspendedException(
    super.message, {
    super.code,
    super.originalError,
    super.stackTrace,
  });

  factory TenantSuspendedException.suspended({
    String? message,
    dynamic originalError,
    StackTrace? stackTrace,
  }) {
    return TenantSuspendedException(
      message ?? ErrorMessages.tenantSuspended,
      code: errorCode,
      originalError: originalError,
      stackTrace: stackTrace,
    );
  }

  static TenantSuspendedException? tryFromResponseBody(String body) {
    if (body.isEmpty) return null;
    try {
      final decoded = json.decode(body);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['code'] != errorCode) return null;
      final rawMessage = decoded['message'];
      return TenantSuspendedException.suspended(
        message: rawMessage is String && rawMessage.trim().isNotEmpty
            ? rawMessage
            : null,
      );
    } catch (_) {
      return null;
    }
  }

  static bool isTenantSuspended(Object? error) {
    if (error is TenantSuspendedException) return true;
    return error is AppException && error.code == errorCode;
  }
}
