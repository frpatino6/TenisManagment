import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';

void main() {
  test('fill alpha and blur stay within the glass range', () {
    expect(FrostedPanel.minFillAlpha, greaterThanOrEqualTo(0.45));
    expect(FrostedPanel.maxFillAlpha, lessThanOrEqualTo(0.70));
    expect(FrostedPanel.blurSigma, inInclusiveRange(24, 34));
  });

  testWidgets('FrostedInk.of returns dark inks in dark theme', (tester) async {
    late FrostedInk resolved;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: Builder(
          builder: (context) {
            resolved = FrostedInk.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(resolved.ink, equals(FrostedInk.dark.ink));
    expect(resolved.accent, equals(FrostedInk.dark.accent));
    expect(resolved.danger, equals(FrostedInk.dark.danger));
  });

  testWidgets('renders a grouped blur over the gradient in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: const Stack(
          children: [
            FrostedBackground(),
            FrostedPanel(child: Text('content')),
          ],
        ),
      ),
    );

    expect(find.text('content'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
