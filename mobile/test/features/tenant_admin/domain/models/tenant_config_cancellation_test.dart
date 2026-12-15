import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_config_model.dart';

void main() {
  group('validateCancellationWindowHours', () {
    test('accepts the limits and values in between', () {
      expect(validateCancellationWindowHours('2'), isNull);
      expect(validateCancellationWindowHours('24'), isNull);
      expect(validateCancellationWindowHours('72'), isNull);
    });

    test('rejects values outside 2 to 72', () {
      expect(validateCancellationWindowHours('1'), isNotNull);
      expect(validateCancellationWindowHours('0'), isNotNull);
      expect(validateCancellationWindowHours('73'), isNotNull);
    });

    test('rejects empty and non whole numbers', () {
      expect(validateCancellationWindowHours(null), isNotNull);
      expect(validateCancellationWindowHours(''), isNotNull);
      expect(validateCancellationWindowHours('2.5'), isNotNull);
      expect(validateCancellationWindowHours('abc'), isNotNull);
    });
  });

  group('TenantConfigData cancellation window', () {
    test('reads the window from cancellationPolicy', () {
      final config = TenantConfigData.fromJson({
        'cancellationPolicy': {'windowHours': 48},
      });

      expect(config.cancellationWindowHours, 48);
    });

    test('has no value when the club never configured it', () {
      expect(TenantConfigData.fromJson({}).cancellationWindowHours, isNull);
      expect(
        TenantConfigData.fromJson({
          'cancellationPolicy': <String, dynamic>{},
        }).cancellationWindowHours,
        isNull,
      );
    });

    test('sends cancellationPolicy only when there is a value', () {
      expect(
        const TenantConfigData().toJson().containsKey('cancellationPolicy'),
        isFalse,
      );
      expect(
        const TenantConfigData(cancellationWindowHours: 36).toJson(),
        containsPair('cancellationPolicy', {'windowHours': 36}),
      );
    });
  });
}
