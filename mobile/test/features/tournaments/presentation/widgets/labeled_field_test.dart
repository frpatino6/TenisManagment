import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tournaments/presentation/widgets/labeled_field.dart';

void main() {
  testWidgets('should name the field for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LabeledField(label: 'Nombre del Torneo', child: TextField()),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byType(TextField)),
      isSemantics(label: 'Nombre del Torneo', isTextField: true),
    );
    semantics.dispose();
  });
}
