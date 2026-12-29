import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance() + 0.05;
  final lb = b.computeLuminance() + 0.05;
  return la > lb ? la / lb : lb / la;
}

void _expectReadable(FrostedInk ink, List<Color> surfaces) {
  for (final surface in surfaces) {
    for (final color in [ink.ink, ink.accent, ink.danger]) {
      expect(_contrast(color, surface), greaterThanOrEqualTo(4.5));
    }
  }
}

void main() {
  const palettes = {
    'student': FrostedPalette.student,
    'professor': FrostedPalette.professor,
    'admin': FrostedPalette.admin,
    'owner': FrostedPalette.owner,
  };

  for (final MapEntry(key: name, value: palette) in palettes.entries) {
    test('$name light inks reach 4.5:1 on glass and buttons', () {
      for (final backdrop in [
        ...palette.lightBackground,
        Colors.black,
        Colors.white,
      ]) {
        final glass = Color.alphaBlend(
          Colors.white.withValues(alpha: FrostedPanel.minFillAlpha),
          backdrop,
        );
        _expectReadable(palette.light, [
          glass,
          Color.alphaBlend(Colors.white.withValues(alpha: 0.35), glass),
          Color.alphaBlend(
            palette.light.accent.withValues(
              alpha: FrostedPanel.buttonTintAlpha,
            ),
            glass,
          ),
        ]);
      }
    });

    test('$name dark inks reach 4.5:1 on glass and buttons', () {
      for (final backdrop in palette.darkBackground) {
        final glass = Color.alphaBlend(
          palette.darkGlass.withValues(alpha: FrostedPanel.darkBottomFillAlpha),
          backdrop,
        );
        _expectReadable(palette.dark, [
          glass,
          Color.alphaBlend(
            Colors.white.withValues(alpha: FrostedPanel.darkButtonNeutralAlpha),
            glass,
          ),
          Color.alphaBlend(
            palette.dark.accent.withValues(
              alpha: FrostedPanel.darkButtonTintAlpha,
            ),
            glass,
          ),
        ]);
      }
    });
  }

  testWidgets('FrostedScope applies its palette, also inside dialogs', (
    tester,
  ) async {
    late BuildContext inner;
    FrostedInk? inDialog;
    await tester.pumpWidget(
      MaterialApp(
        home: FrostedScope(
          palette: FrostedPalette.admin,
          child: Builder(
            builder: (context) {
              inner = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(FrostedInk.of(inner), same(FrostedPalette.admin.light));
    expect(find.byType(FrostedBackground), findsOneWidget);

    showDialog<void>(
      context: inner,
      builder: (context) {
        inDialog = FrostedInk.of(context);
        return const SizedBox();
      },
    );
    await tester.pump();

    expect(inDialog, same(FrostedPalette.admin.light));
  });

  testWidgets('without a scope the student palette is used', (tester) async {
    late FrostedPalette resolved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            resolved = FrostedPalette.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(resolved, same(FrostedPalette.student));
  });
}
