import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/core/widgets/loading_screen.dart';

import '../../helpers/large_text.dart';

void main() {
  group('LoadingScreen', () {
    testWidgets('should display loading screen with message', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(home: LoadingScreen(message: 'Cargando...')),
        ),
      );

      // Pump a few frames to allow animations to start
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Cargando...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Clean up by disposing the widget tree
      await tester.pumpWidget(Container());
      await tester.pumpAndSettle();
    });

    testWidgets(
      'should display loading indicator when message is not provided',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(child: MaterialApp(home: LoadingScreen())),
        );

        // Pump a few frames to allow animations to start
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Should display loading indicator and icon
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        final image = tester.widget<Image>(find.byType(Image));
        expect((image.image as AssetImage).assetName, 'assets/app_icon.png');

        // Clean up
        await tester.pumpWidget(Container());
        await tester.pumpAndSettle();
      },
    );

    testWidgets('should be full screen', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(home: LoadingScreen(message: 'Loading')),
        ),
      );

      await tester.pump();

      // LoadingScreen should be a Scaffold (full screen)
      expect(find.byType(Scaffold), findsOneWidget);

      // Clean up
      await tester.pumpWidget(Container());
      await tester.pumpAndSettle();
    });

    for (final brightness in Brightness.values) {
      testWidgets(
        'should fit large text on a small phone in ${brightness.name}',
        (tester) async {
          useSmallPhone(tester);
          await tester.pumpWidget(
            ProviderScope(
              child: largeTextApp(
                const LoadingScreen(message: 'Verificando autenticación...'),
                brightness,
              ),
            ),
          );
          await tester.pump(const Duration(seconds: 1));

          expect(tester.takeException(), isNull);
          expect(find.byType(FrostedSurface), findsOneWidget);

          await tester.pumpWidget(Container());
          await tester.pumpAndSettle();
        },
      );
    }
  });
}
