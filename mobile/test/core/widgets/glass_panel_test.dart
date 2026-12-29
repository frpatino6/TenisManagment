import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/glass_panel.dart';

void main() {
  Widget host(Widget child, {Brightness brightness = Brightness.light}) {
    return MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(body: child),
    );
  }

  group('GlassPanel', () {
    testWidgets('skips the backdrop filter without blur', (tester) async {
      await tester.pumpWidget(host(const GlassPanel(child: Text('content'))));

      expect(find.text('content'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('clips a single backdrop filter when blurred', (tester) async {
      await tester.pumpWidget(
        host(
          const GlassPanel(blur: 12, child: Text('content')),
          brightness: Brightness.dark,
        ),
      );

      expect(
        find.ancestor(
          of: find.byType(BackdropFilter),
          matching: find.byType(ClipRRect),
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders the background', (tester) async {
      await tester.pumpWidget(host(const GlassBackground()));

      expect(find.byType(GlassBackground), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
