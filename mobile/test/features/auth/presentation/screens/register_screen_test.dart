import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/auth/presentation/screens/register_screen.dart';

import '../../../../helpers/large_text.dart';

void main() {
  group('RegisterScreen', () {
    Future<void> pump(WidgetTester tester, Brightness brightness) async {
      useSmallPhone(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthProvider.overrideWith((ref) => const Stream.empty()),
          ],
          child: largeTextApp(const RegisterScreen(), brightness),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final brightness in Brightness.values) {
      testWidgets(
        'should fit large text on a small phone in ${brightness.name}',
        (tester) async {
          await pump(tester, brightness);
          tester.state<FormState>(find.byType(Form)).validate();
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Inicia sesión'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(FrostedSurface), findsOneWidget);
          expect(
            tester
                .widget<FrostedScaffold>(find.byType(FrostedScaffold))
                .palette,
            FrostedPalette.student,
          );
        },
      );
    }

    testWidgets('should stack role options with large text', (tester) async {
      await pump(tester, Brightness.light);

      expect(
        tester.getTopLeft(find.text('Profesor')).dy,
        greaterThan(tester.getTopLeft(find.text('Estudiante')).dy),
      );
    });

    testWidgets('should select professor role', (tester) async {
      await pump(tester, Brightness.light);
      await tester.ensureVisible(find.text('Profesor'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profesor'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
            .groupValue,
        'professor',
      );
    });
  });
}
