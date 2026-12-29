import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/onboarding_status_model.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/onboarding_wizard.dart';

void main() {
  const incompleteSteps = OnboardingStepsModel(
    profile: true,
    hours: false,
    courts: false,
    pricing: false,
    professors: false,
  );

  Widget buildWidget(OnboardingStatusModel status) {
    return ProviderScope(
      overrides: [
        frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
        onboardingStatusProvider.overrideWithValue(AsyncValue.data(status)),
      ],
      child: const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: OnboardingWizard())),
      ),
    );
  }

  group('OnboardingWizard', () {
    testWidgets('shows all five steps with status icons', (tester) async {
      await tester.pumpWidget(
        buildWidget(
          const OnboardingStatusModel(
            steps: incompleteSteps,
            isComplete: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final id in [
        'profile',
        'hours',
        'courts',
        'pricing',
        'professors',
      ]) {
        expect(find.byKey(ValueKey('onboarding-step-$id')), findsOneWidget);
        expect(
          find.byKey(ValueKey('onboarding-step-$id-button')),
          findsOneWidget,
        );
      }
      expect(find.text('Datos del club y logo'), findsOneWidget);
      expect(find.text('Horarios'), findsOneWidget);
      expect(find.text('Canchas'), findsOneWidget);
      expect(find.text('Precios'), findsOneWidget);
      expect(find.text('Profesores'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(4));
    });

    testWidgets('highlights incomplete steps', (tester) async {
      await tester.pumpWidget(
        buildWidget(
          const OnboardingStatusModel(
            steps: incompleteSteps,
            isComplete: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Paso 1 de 5 completados'), findsOneWidget);
      expect(find.text('Completado'), findsOneWidget);
      expect(find.text('Revisar'), findsOneWidget);
      expect(find.text('Configurar'), findsNWidgets(4));
      expect(find.text('Configuración incompleta'), findsOneWidget);
      expect(
        find.text('Días y horas de atención para reservas.'),
        findsOneWidget,
      );
    });

    testWidgets('shows congratulations message when complete', (tester) async {
      await tester.pumpWidget(
        buildWidget(
          const OnboardingStatusModel(
            steps: OnboardingStepsModel(
              profile: true,
              hours: true,
              courts: true,
              pricing: true,
              professors: true,
            ),
            isComplete: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('¡Tu club está listo!'), findsOneWidget);
      expect(find.text('Ir al dashboard'), findsOneWidget);
      expect(find.byIcon(Icons.celebration_outlined), findsOneWidget);
      expect(
        find.byKey(const ValueKey('onboarding-step-profile')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('onboarding-step-professors')),
        findsNothing,
      );
    });

    testWidgets('marks professors step as optional when incomplete', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildWidget(
          const OnboardingStatusModel(
            steps: incompleteSteps,
            isComplete: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Opcional'), findsOneWidget);
    });
  });
}
