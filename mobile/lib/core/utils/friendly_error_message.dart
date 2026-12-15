import 'dart:async';

import '../exceptions/exceptions.dart';

class FriendlyErrorMessage {
  FriendlyErrorMessage._();

  static const String _generic = 'Algo salió mal. Inténtalo de nuevo.';
  static const String _noConnection =
      'Revisa tu conexión a internet e inténtalo de nuevo.';
  static const String _sessionExpired =
      'Tu sesión expiró. Inicia sesión de nuevo.';
  static const String _forbidden = 'No tienes permiso para hacer esta acción.';
  static const String _notFound = 'No encontramos lo que buscabas.';
  static const String _serverError =
      'El servidor tiene problemas en este momento. Inténtalo más tarde.';

  static final RegExp _statusCodePattern = RegExp(r'SERVER_ERROR_(\d{3})');

  static String from(Object? error) {
    if (error is ScheduleException) return error.userMessage;
    if (error is TimeoutException || _isConnectionError(error)) {
      return _noConnection;
    }
    if (error is NetworkException) return _fromNetworkException(error);
    if (error is AuthException && error.code == 'TOKEN_EXPIRED') {
      return _sessionExpired;
    }
    if (error is AppException && error.userMessage.isNotEmpty) {
      return error.userMessage;
    }
    return _generic;
  }

  static String _fromNetworkException(NetworkException error) {
    if (error.code == 'NO_CONNECTION' || error.code == 'TIMEOUT') {
      return _noConnection;
    }
    final statusCode = int.tryParse(
      _statusCodePattern.firstMatch(error.code ?? '')?.group(1) ?? '',
    );
    return switch (statusCode) {
      401 => _sessionExpired,
      403 => _forbidden,
      404 => _notFound,
      final code? when code >= 500 => _serverError,
      _ => _generic,
    };
  }

  static bool _isConnectionError(Object? error) {
    final text = error.toString().toLowerCase();
    return text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('clientexception') ||
        text.contains('network-request-failed');
  }
}
