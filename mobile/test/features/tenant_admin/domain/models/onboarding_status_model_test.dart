import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/onboarding_status_model.dart';

void main() {
  group('OnboardingStatusModel', () {
    test('fromJson parses valid data', () {
      final model = OnboardingStatusModel.fromJson({
        'steps': {
          'profile': true,
          'hours': true,
          'courts': true,
          'pricing': false,
          'professors': true,
        },
        'isComplete': true,
        'completedAt': '2026-12-28T10:30:00.000Z',
      });

      expect(model.steps.profile, isTrue);
      expect(model.steps.hours, isTrue);
      expect(model.steps.courts, isTrue);
      expect(model.steps.pricing, isFalse);
      expect(model.steps.professors, isTrue);
      expect(model.isComplete, isTrue);
      expect(model.completedAt, DateTime.parse('2026-12-28T10:30:00.000Z'));
      expect(model.hasRequiredSteps, isTrue);
    });

    test('fromJson handles null completedAt', () {
      final model = OnboardingStatusModel.fromJson({
        'steps': {'profile': true, 'hours': false},
        'isComplete': false,
        'completedAt': null,
      });

      expect(model.completedAt, isNull);
      expect(model.isComplete, isFalse);
      expect(model.steps.hours, isFalse);
      expect(model.steps.courts, isFalse);
      expect(model.steps.professors, isFalse);
      expect(model.hasRequiredSteps, isFalse);
    });

    test('toJson round-trip preserves data', () {
      final original = OnboardingStatusModel(
        steps: const OnboardingStepsModel(
          profile: true,
          hours: true,
          courts: false,
          pricing: true,
          professors: false,
        ),
        isComplete: false,
        completedAt: DateTime.utc(2026, 12, 28, 10, 30),
      );

      final encoded = original.toJson();
      final decoded = OnboardingStatusModel.fromJson(encoded);

      expect(decoded, original);
      expect(decoded.toJson(), encoded);
    });

    test('toJson round-trip with null completedAt', () {
      final original = OnboardingStatusModel(
        steps: const OnboardingStepsModel(
          profile: false,
          hours: false,
          courts: false,
          pricing: false,
          professors: false,
        ),
        isComplete: false,
      );

      final decoded = OnboardingStatusModel.fromJson(original.toJson());

      expect(decoded, original);
      expect(decoded.completedAt, isNull);
    });
  });
}
