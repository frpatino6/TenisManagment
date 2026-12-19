import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/config/app_config.dart';
import 'package:tennis_management/core/config/environment.dart';

void main() {
  group('AppConfig', () {
    test('should normalize override urls with api suffix and slashes', () {
      expect(
        AppConfig.normalizeBackendUrl('http://localhost:3000/api'),
        equals('http://localhost:3000'),
      );
      expect(
        AppConfig.normalizeBackendUrl(' http://localhost:3000/api/ '),
        equals('http://localhost:3000'),
      );
      expect(
        AppConfig.normalizeBackendUrl('http://localhost:3000'),
        equals('http://localhost:3000'),
      );
    });

    test('should keep production url when no override is defined', () {
      AppConfig.setEnvironment(Environment.production);
      expect(
        AppConfig.backendUrl,
        equals('https://tenismanagment.onrender.com'),
      );
      expect(
        AppConfig.apiBaseUrl,
        equals('https://tenismanagment.onrender.com/api'),
      );
    });
  });
}
