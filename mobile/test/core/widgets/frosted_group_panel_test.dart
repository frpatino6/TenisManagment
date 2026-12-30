import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_group_panel.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';

void main() {
  testWidgets('keeps the header and content inside one panel', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FrostedGroupPanel(
            title: 'Grupo',
            icon: Icons.favorite,
            trailing: Text('extra'),
            children: [Text('contenido')],
          ),
        ),
      ),
    );

    expect(find.byType(FrostedPanel), findsOneWidget);
    for (final text in ['Grupo', 'extra', 'contenido']) {
      expect(
        find.descendant(
          of: find.byType(FrostedPanel),
          matching: find.text(text),
        ),
        findsOneWidget,
      );
    }
    expect(
      tester.getSemantics(find.text('Grupo')),
      isSemantics(label: 'Grupo', isHeader: true),
    );
    handle.dispose();
  });
}
