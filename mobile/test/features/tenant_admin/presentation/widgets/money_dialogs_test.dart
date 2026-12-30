import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/balance_adjustment_dialog.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/manual_collection_dialog.dart';

import '../../../../helpers/large_text.dart';

void main() {
  Future<void> open(
    WidgetTester tester,
    Future<void> Function(BuildContext) show,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => show(context),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('manual collection requires a method', (tester) async {
    ManualCollection? result;
    await open(tester, (context) async {
      result = await showManualCollectionDialog(
        context,
        title: 'Confirmar Cobro',
        message: 'Mensaje',
      );
    });

    await tester.tap(find.text('Confirmar Pago'));
    await tester.pumpAndSettle();
    expect(find.text('Selecciona el método de pago'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transferencia').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar Pago'));
    await tester.pumpAndSettle();

    expect(result, (method: 'transfer', note: null));
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'manual collection fits large text in ${brightness.name} mode',
      (tester) async {
        useSmallPhone(tester);
        await tester.pumpWidget(
          largeTextApp(
            const ManualCollectionDialog(
              title: 'Confirmar Cobro',
              message: 'Mensaje',
            ),
            brightness,
          ),
        );

        await tester.tap(find.text('Confirmar Pago'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Transferencia'), findsWidgets);
      },
    );
  }

  testWidgets('balance adjustment requires a reason of 3 characters', (
    tester,
  ) async {
    BalanceAdjustment? result;
    await open(tester, (context) async {
      result = await showDialog<BalanceAdjustment>(
        context: context,
        builder: (_) => const BalanceAdjustmentDialog(),
      );
    });

    await tester.enterText(find.byType(TextFormField).first, '100');
    await tester.enterText(find.byType(TextFormField).last, ' ab ');
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Escribe un motivo (mínimo 3 caracteres)'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextFormField).last, ' abono ');
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(result, (amount: 100.0, type: 'add', reason: 'abono'));
  });
}
