import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';

import '../../helpers/large_text.dart';

Widget row({VoidCallback? onTap, VoidCallback? onAction}) => GlassListRow(
  leading: GlassListDateBlock(date: DateTime(2024, 3, 5)),
  title: 'Maximiliano Rodríguez Fernández',
  subtitles: const ['Clase individual · Cancha 1'],
  value: r'$1.234.567.890',
  status: const GlassListStatus(icon: Icons.pending, label: 'Pendiente'),
  onTap: onTap,
  actionLabel: 'Cancelar',
  onAction: onAction,
);

void main() {
  setUpAll(() => initializeDateFormatting());

  testWidgets('row shows its content and reacts to tap and action', (
    tester,
  ) async {
    var taps = 0;
    var actions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: row(onTap: () => taps++, onAction: () => actions++),
        ),
      ),
    );

    await tester.tap(find.text('Maximiliano Rodríguez Fernández'));
    await tester.tap(find.text('Cancelar'));

    expect((taps, actions), (1, 1));
    expect(find.text('Pendiente'), findsOneWidget);
    expect(
      tester.getSize(find.byType(TextButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('row hides the action when there is none', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: row())));

    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('group shows title, counter and dividers', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GlassListGroup(title: 'Hoy', detail: '2', rows: [row(), row()]),
        ),
      ),
    );

    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('sliver list builds its rows lazily', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              GlassSliverList(itemCount: 200, itemBuilder: (_, _) => row()),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(GlassListRow).evaluate().length, lessThan(20));
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits a small phone with large text in ${brightness.name}', (
      tester,
    ) async {
      useSmallPhone(tester);
      await tester.pumpWidget(
        largeTextApp(
          Scaffold(
            body: SingleChildScrollView(
              child: GlassListPanel(
                rows: [row(onTap: () {}, onAction: () {})],
              ),
            ),
          ),
          brightness,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('date block draws only a border when not filled', (tester) async {
    await initializeDateFormatting('es');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GlassListDateBlock(date: DateTime(2024, 3, 5), filled: false),
        ),
      ),
    );

    final box = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(GlassListDateBlock),
        matching: find.byType(DecoratedBox),
      ),
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, isNull);
    expect(decoration.border, isNotNull);
  });
}
