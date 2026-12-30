import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/utils/currency_utils.dart';

void main() {
  test('should format with thousands separator', () {
    expect(CurrencyUtils.format(38000), r'$38.000');
    expect(CurrencyUtils.format(0), r'$0');
    expect(CurrencyUtils.format(-38000), r'-$38.000');
  });

  test('should rewrite server amounts inside a text', () {
    expect(
      CurrencyUtils.formatAmountsInText(r'Pago de $38,000.'),
      r'Pago de $38.000.',
    );
    expect(CurrencyUtils.formatAmountsInText(r'$100000.00'), r'$100.000');
  });

  test('should keep amounts already formatted', () {
    expect(
      CurrencyUtils.formatAmountsInText(r'$38.000 y $4.986.000'),
      r'$38.000 y $4.986.000',
    );
  });
}
