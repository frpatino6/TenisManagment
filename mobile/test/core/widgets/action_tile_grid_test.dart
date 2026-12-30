import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/action_tile_grid.dart';

void main() {
  Future<void> pumpGrid(
    WidgetTester tester, {
    double scale = 1,
    VoidCallback? onTap,
  }) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: ActionTileGrid(
                columnOptions: const [3, 2, 1],
                actions: [
                  for (final title in ['Uno', 'Estadísticas', 'Tres'])
                    QuickAction(
                      title: title,
                      icon: Icons.star,
                      color: Colors.teal,
                      onTap: onTap ?? () {},
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('uses fewer columns when labels grow', (tester) async {
    await pumpGrid(tester, scale: 3);

    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.text('Tres')).dy,
      greaterThan(tester.getTopLeft(find.text('Uno')).dy),
    );
  });

  testWidgets('announces each tile once as a button and taps it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await pumpGrid(tester, onTap: () => taps++);

    expect(
      tester.getSemantics(find.text('Uno')),
      isSemantics(label: 'Uno', isButton: true),
    );
    await tester.tap(find.text('Uno'));
    expect(taps, 1);
    handle.dispose();
  });
}
