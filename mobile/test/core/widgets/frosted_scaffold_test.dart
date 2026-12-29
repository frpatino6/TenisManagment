import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/core/widgets/frosted_theme.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

const _palettes = [
  FrostedPalette.student,
  FrostedPalette.professor,
  FrostedPalette.admin,
  FrostedPalette.owner,
];

void main() {
  test('maps each role to its palette', () {
    expect(frostedPaletteForRole('student'), FrostedPalette.student);
    expect(frostedPaletteForRole('professor'), FrostedPalette.professor);
    expect(frostedPaletteForRole('tenant_admin'), FrostedPalette.admin);
    expect(frostedPaletteForRole('super_admin'), FrostedPalette.owner);
    expect(frostedPaletteForRole(null), FrostedPalette.student);
  });

  test('component colors keep a contrast of at least 4.5', () {
    for (final palette in _palettes) {
      for (final brightness in Brightness.values) {
        final theme = frostedTheme(ThemeData(brightness: brightness), palette);
        final scheme = theme.colorScheme;
        final isDark = brightness == Brightness.dark;
        final backgrounds = isDark
            ? palette.darkBackground
            : palette.lightBackground.take(2);

        for (final background in backgrounds) {
          Color on(Color surface) => Color.alphaBlend(surface, background);
          final pairs = <(Color, Color)>[
            (theme.appBarTheme.foregroundColor!, background),
            (theme.tabBarTheme.labelColor!, background),
            (scheme.onSurface, on(theme.cardTheme.color!)),
            (scheme.onSurface, on(theme.chipTheme.backgroundColor!)),
            (scheme.onSurface, theme.chipTheme.selectedColor!),
            (scheme.primary, on(theme.inputDecorationTheme.fillColor!)),
            (scheme.error, on(theme.inputDecorationTheme.fillColor!)),
            (scheme.onSurface, on(theme.dialogTheme.backgroundColor!)),
            (scheme.primary, on(theme.bottomSheetTheme.backgroundColor!)),
            (scheme.onPrimary, scheme.primary),
            (
              theme.snackBarTheme.contentTextStyle!.color!,
              theme.snackBarTheme.backgroundColor!,
            ),
          ];
          for (final (foreground, surface) in pairs) {
            expect(_contrast(foreground, surface), greaterThanOrEqualTo(4.5));
          }
        }
      }
    }
  });

  testWidgets('renders slots, back button and themes dialogs', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.professor),
        ],
        child: const MaterialApp(home: SizedBox()),
      ),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => FrostedScaffold(
          title: const Text('Titulo'),
          actions: const [Icon(Icons.add)],
          floatingActionButton: const Icon(Icons.star),
          bottomNavigationBar: const Text('pie'),
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const AlertDialog(content: Text('dialogo')),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Titulo'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.text('pie'), findsOneWidget);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('dialogo'));
    expect(
      Theme.of(context).colorScheme.primary,
      FrostedPalette.professor.light.accent,
    );
    expect(FrostedPalette.of(context), FrostedPalette.professor);
  });

  testWidgets('surface does not blur and handles taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: FrostedSurface(onTap: () => taps++, child: const Text('fila')),
        ),
      ),
    );

    await tester.tap(find.text('fila'));
    expect(taps, 1);
    expect(find.byType(BackdropFilter), findsNothing);
    expect(
      tester.getSize(find.byType(InkWell)).height,
      greaterThanOrEqualTo(48),
    );
  });
}
