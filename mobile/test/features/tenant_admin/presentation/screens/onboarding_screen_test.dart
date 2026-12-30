import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/onboarding_status_model.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/onboarding_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/onboarding_wizard.dart';

import '../../../../helpers/large_text.dart';

void main() {
  const status = OnboardingStatusModel(
    steps: OnboardingStepsModel(
      profile: true,
      hours: false,
      courts: false,
      pricing: false,
      professors: false,
    ),
    isComplete: false,
  );

  Widget buildWidget() {
    return ProviderScope(
      overrides: [
        frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
        onboardingStatusProvider.overrideWithValue(AsyncValue.data(status)),
      ],
      child: const MaterialApp(home: OnboardingScreen()),
    );
  }

  group('OnboardingScreen', () {
    testWidgets('shows AppBar with title Configura tu club', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Configura tu club'), findsOneWidget);
    });

    testWidgets('contains OnboardingWizard', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingWizard), findsOneWidget);
    });

    for (final brightness in Brightness.values) {
      testWidgets('keeps words whole with large text ${brightness.name}', (
        tester,
      ) async {
        useSmallPhone(tester);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
              onboardingStatusProvider.overrideWithValue(
                AsyncValue.data(status),
              ),
            ],
            child: largeTextApp(const OnboardingScreen(), brightness),
          ),
        );
        await tester.pumpAndSettle();

        final title = find.text('Precios');
        await tester.scrollUntilVisible(title, 200);
        expect(tester.getSize(title).height, lessThan(60));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
