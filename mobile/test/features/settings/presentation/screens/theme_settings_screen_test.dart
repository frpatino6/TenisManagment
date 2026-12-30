import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tennis_management/core/theme/theme_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/settings/presentation/screens/theme_settings_screen.dart';

import '../../../../helpers/large_text.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget app(Brightness brightness) => ProviderScope(
    overrides: [
      frostedPaletteProvider.overrideWithValue(FrostedPalette.professor),
    ],
    child: largeTextApp(const ThemeSettingsScreen(), brightness),
  );

  for (final brightness in Brightness.values) {
    testWidgets('should not overflow with large text in ${brightness.name}', (
      tester,
    ) async {
      useSmallPhone(tester);
      await tester.pumpWidget(app(brightness));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(FrostedScaffold), findsOneWidget);
    });
  }

  testWidgets('should store the chosen theme', (tester) async {
    await tester.pumpWidget(app(Brightness.light));
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ThemeSettingsScreen)),
    );
    expect(container.read(themeProvider), AppThemeMode.dark);
  });
}
