import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/config/app_config.dart';

import '../../../../core/constants/timeouts.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/logging/logger.dart';
import '../../../../core/services/http_client.dart';

class PaymentService {
  String get _baseUrl => AppConfig.apiBaseUrl;
  final FirebaseAuth _auth;
  final AppHttpClient _httpClient;
  final _logger = AppLogger.tag('PaymentService');

  PaymentService({
    FirebaseAuth? firebaseAuth,
    required AppHttpClient httpClient,
  }) : _auth = firebaseAuth ?? FirebaseAuth.instance,
       _httpClient = httpClient;

  /// Inicia el proceso de pago.
  ///
  /// [amount] Monto a pagar.
  /// [tenantId] ID del tenant.
  /// [bookingData] Información opcional de la reserva.
  /// [redirectUrl] URL de redirección tras el pago.
  Future<Map<String, dynamic>> initPayment(
    double amount,
    String tenantId, {
    Map<String, dynamic>? bookingData,
    String? redirectUrl,
  }) async {
    _logger.info('Initializing payment for amount: $amount, tenant: $tenantId');

    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw AuthException.notAuthenticated();
      }

      // IMPORTANTE:
      // Usamos el ID Token de Firebase.
      // El backend DEBE usar firebaseAuthMiddleware en la ruta /payments/init
      // para verificar este token.
      final idToken = await user.getIdToken(true);
      if (idToken == null) {
        throw AuthException.tokenExpired(
          message: 'No se pudo obtener el token de autenticación',
        );
      }

      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/payments/init'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
              'X-Tenant-ID': tenantId,
            },
            body: jsonEncode({
              'amount': amount,
              'currency': 'COP',
              if (bookingData != null) 'bookingInfo': bookingData,
              if (redirectUrl != null) 'redirectUrl': redirectUrl,
            }),
          )
          .timeout(Timeouts.httpRequest);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _logger.info('Payment initialized successfully', {
          'reference': data['reference'],
        });
        return data;
      } else {
        String errorMessage = 'Error al iniciar pago';
        try {
          final errorData = jsonDecode(response.body);
          errorMessage =
              errorData['message'] ??
              errorData['error'] ??
              errorData['details'] ??
              errorMessage;
        } catch (_) {}

        _logger.error('Failed to init payment', error: response.body);
        throw NetworkException.serverError(
          message: errorMessage,
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      _logger.error('Error initializing payment', error: e, stackTrace: stack);
      if (e is AppException) rethrow;
      throw NetworkException.serverError(message: 'Error de conexión');
    }
  }

  /// Obtiene el estado de una transacción.
  ///
  /// Requiere [transactionId] o [reference].
  Future<Map<String, dynamic>> getTransactionStatus({
    String? transactionId,
    String? reference,
    required String tenantId,
  }) async {
    if ((transactionId == null || transactionId.isEmpty) &&
        (reference == null || reference.isEmpty)) {
      throw ValidationException('transactionId o reference requerido');
    }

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

      final response = await _httpClient
          .get(
            Uri.parse(
              '$_baseUrl/payments/transaction-status'
              '?transactionId=${transactionId ?? ''}'
              '&reference=${reference ?? ''}',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
              'X-Tenant-ID': tenantId,
            },
          )
          .timeout(Timeouts.httpRequestShort);

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }

      throw NetworkException.serverError(
        message: 'Error consultando estado de pago',
        statusCode: response.statusCode,
      );
    } catch (e, stack) {
      _logger.error(
        'Error getting transaction status',
        error: e,
        stackTrace: stack,
      );
      if (e is AppException) rethrow;
      throw NetworkException.serverError(message: 'Error de conexión');
    }
  }
}
