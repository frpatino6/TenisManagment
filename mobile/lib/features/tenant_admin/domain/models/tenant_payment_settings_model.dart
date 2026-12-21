import 'package:equatable/equatable.dart';

const String maskedPaymentKey = '••••••••';

bool isMaskedPaymentKey(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty || trimmed == maskedPaymentKey;
}

enum TenantPaymentStatus { ready, pendingConfiguration, disabled }

TenantPaymentStatus _parsePaymentStatus(String? value) {
  switch (value) {
    case 'ready':
      return TenantPaymentStatus.ready;
    case 'pending_configuration':
      return TenantPaymentStatus.pendingConfiguration;
    default:
      return TenantPaymentStatus.disabled;
  }
}

/// Estado de cobros online del club. Nunca contiene llaves: el backend solo
/// informa si están guardadas.
class TenantPaymentSettingsModel extends Equatable {
  final bool configured;
  final bool isTest;
  final bool enabled;
  final TenantPaymentStatus status;

  const TenantPaymentSettingsModel({
    required this.configured,
    required this.isTest,
    required this.enabled,
    required this.status,
  });

  factory TenantPaymentSettingsModel.fromJson(Map<String, dynamic> json) {
    return TenantPaymentSettingsModel(
      configured: json['configured'] as bool? ?? false,
      isTest: json['isTest'] as bool? ?? true,
      enabled: json['enabled'] as bool? ?? false,
      status: _parsePaymentStatus(json['status'] as String?),
    );
  }

  bool get isReady => status == TenantPaymentStatus.ready;

  String get statusLabel {
    switch (status) {
      case TenantPaymentStatus.ready:
        return 'Cobros online activos';
      case TenantPaymentStatus.pendingConfiguration:
        return 'Pendiente de configurar';
      case TenantPaymentStatus.disabled:
        return 'Cobros online desactivados';
    }
  }

  @override
  List<Object?> get props => [configured, isTest, enabled, status];
}

/// Payload de `PUT /api/tenant/payment-settings`. Las llaves nulas, vacías o
/// enmascaradas no se envían, para que el backend conserve las guardadas.
class TenantPaymentSettingsUpdate extends Equatable {
  final String? pubKey;
  final String? integrityKey;
  final String? eventsKey;
  final bool isTest;
  final bool enableOnlinePayments;

  const TenantPaymentSettingsUpdate({
    this.pubKey,
    this.integrityKey,
    this.eventsKey,
    required this.isTest,
    required this.enableOnlinePayments,
  });

  String? _sanitizeKey(String? value) {
    if (isMaskedPaymentKey(value)) return null;
    return value!.trim();
  }

  Map<String, dynamic> toJson() {
    final pub = _sanitizeKey(pubKey);
    final integrity = _sanitizeKey(integrityKey);
    final events = _sanitizeKey(eventsKey);
    return {
      if (pub != null) 'pubKey': pub,
      if (integrity != null) 'integrityKey': integrity,
      if (events != null) 'eventsKey': events,
      'isTest': isTest,
      'enableOnlinePayments': enableOnlinePayments,
    };
  }

  @override
  String toString() {
    return 'TenantPaymentSettingsUpdate(isTest: $isTest, '
        'enableOnlinePayments: $enableOnlinePayments, '
        'pubKey: ${_sanitizeKey(pubKey) != null ? '<set>' : '<unchanged>'}, '
        'integrityKey: '
        '${_sanitizeKey(integrityKey) != null ? '<set>' : '<unchanged>'}, '
        'eventsKey: ${_sanitizeKey(eventsKey) != null ? '<set>' : '<unchanged>'})';
  }

  @override
  List<Object?> get props => [
    _sanitizeKey(pubKey),
    _sanitizeKey(integrityKey),
    _sanitizeKey(eventsKey),
    isTest,
    enableOnlinePayments,
  ];
}

/// Indica si el admin puede activar cobros online: hace falta que el club ya
/// tenga llaves guardadas o que el formulario traiga las tres.
bool canEnableOnlinePayments({
  required bool configured,
  required String pubKey,
  required String integrityKey,
  required String eventsKey,
}) {
  if (configured) return true;
  return !isMaskedPaymentKey(pubKey) &&
      !isMaskedPaymentKey(integrityKey) &&
      !isMaskedPaymentKey(eventsKey);
}
