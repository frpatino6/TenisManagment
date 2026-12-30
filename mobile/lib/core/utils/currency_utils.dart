import 'package:intl/intl.dart';

class CurrencyUtils {
  static String format(double amount) {
    // Standard thousands separator formatter
    final formatter = NumberFormat('#,###', 'es_CO');
    final sign = amount.round() < 0 ? '-' : '';
    return '$sign\$${formatter.format(amount.abs())}';
  }

  /// Rewrites amounts written by the server, such as "$38,000" or
  /// "$38000.00", with the app money format.
  static String formatAmountsInText(String text) => text.replaceAllMapped(
    RegExp(r'\$(\d{1,3}(?:,\d{3})+|\d+)(\.\d{1,2})?(?![.,]?\d)'),
    (match) => format(
      double.parse('${match[1]!.replaceAll(',', '')}${match[2] ?? ''}'),
    ),
  );

  static String formatWithDecimal(double amount) {
    final formatter = NumberFormat('#,##0.00', 'es_CO');
    return '\$${formatter.format(amount)}';
  }
}
