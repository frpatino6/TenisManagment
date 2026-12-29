import '../../../booking/domain/models/service_type.dart';

const _statusIdLabels = {
  'CONFIRMED': 'Confirmada',
  'PENDING': 'Pendiente',
  'CANCELLED': 'Cancelada',
  'COMPLETED': 'Completada',
};

String membershipLabel(String membershipType) => switch (membershipType) {
  'basic' => 'Básico',
  'premium' => 'Premium',
  _ => membershipType,
};

/// Replaces the identifiers stored inside server texts, for display only.
String localizeStoredText(String text) {
  var result = text;
  for (final type in ServiceType.values) {
    result = result.replaceAll(type.value, type.displayName);
  }
  for (final entry in _statusIdLabels.entries) {
    result = result.replaceAll(RegExp('\\b${entry.key}\\b'), entry.value);
  }
  return result;
}
