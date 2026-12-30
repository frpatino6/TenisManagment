import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/features/payment/presentation/widgets/payment_dialog.dart';

import '../../../../helpers/large_text.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('should use the role tone and fit large text in '
        '${brightness.name} mode', (tester) async {
      useSmallPhone(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            frostedPaletteProvider.overrideWithValue(FrostedPalette.professor),
            currentTenantSuspendedProvider.overrideWithValue(false),
          ],
          child: largeTextApp(const PaymentDialog(), brightness),
        ),
      );
      await tester.tap(find.text('Pagar con Wompi'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Ingresa un monto'), findsOneWidget);
      final ink = brightness == Brightness.dark
          ? FrostedPalette.professor.dark
          : FrostedPalette.professor.light;
      expect(
        Theme.of(
          tester.element(find.byType(TextFormField)),
        ).colorScheme.primary,
        ink.accent,
      );
    });
  }
}
