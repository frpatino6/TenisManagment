import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/tenant_booking_card.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Reporte de Deudas: comprueba que "Deuda Total" sea igual a "Por Balance" +
/// "Por Pendientes". Crea sus propias reservas con cobro pendiente y las limpia.
const _student = 'Estudiante Biosalud';

void main() {
  initE2eBinding();

  num money(String text) =>
      num.parse(text.replaceAll('.', '').replaceAll(RegExp(r'[^0-9-]'), ''));

  List<String> textsIn(WidgetTester tester, Finder finder) => tester
      .widgetList<Text>(
        find.descendant(of: finder, matching: find.byType(Text)),
      )
      .map((text) => text.data ?? '')
      .toList();

  num after(List<String> texts, String label) =>
      money(texts[texts.indexOf(label) + 1]);

  final mismatches = <String>[];

  Future<void> readDebts(WidgetTester tester, String step) async {
    await tap(tester, find.text('Deudas'));
    await waitFor(tester, find.text('Por Balance'));
    await tap(tester, find.byIcon(Icons.refresh));
    await waitFor(tester, find.text('Por Balance'));
    await wait(tester, 3);

    void header(String scope) {
      final texts = textsIn(tester, find.byType(Scaffold).last);
      final total = after(texts, 'Deuda Total');
      final balance = after(texts, 'Por Balance');
      final pending = after(texts, 'Por Pendientes');
      debugPrint(
        'READ $step $scope: total=$total porBalance=$balance '
        'porPendientes=$pending deudores=${after(texts, 'Deudores')}',
      );
      final expected = balance > 0 ? balance : pending;
      if (total != expected) {
        mismatches.add('$step $scope: $total != $expected');
      }
    }

    header('cabecera');
    await shot(tester, 'deudas-$step');
    await tester.enterText(find.byType(TextField), _student);
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 5);
    await waitFor(tester, find.text('Por Balance'));
    header('cabecera-filtrada');

    final card = find.ancestor(
      of: find.text(_student),
      matching: find.byType(GlassListRow),
    );
    if (card.evaluate().isEmpty) {
      debugPrint('READ $step tarjeta: el alumno no aparece');
    } else {
      final texts = textsIn(tester, card.first);
      final total = money(texts.last);
      final balance = after(texts, 'Balance');
      final pending = after(texts, 'Pendientes');
      debugPrint(
        'READ $step tarjeta: total=$total balance=$balance pendientes=$pending',
      );
      final owed = balance < 0 ? -balance : 0;
      final expected = owed > 0 ? owed : pending;
      if (total != expected) {
        mismatches.add('$step tarjeta: $total != $expected');
      }
    }
    await shot(tester, 'deudas-$step-alumno');
    await wait(tester, 4);
    await tester.enterText(find.byType(TextField), '');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 3);
    await back(tester);
    await waitFor(tester, find.text('Día a día'));
  }

  Future<void> confirmFromUi(WidgetTester tester, String bookingId) async {
    await tap(tester, find.text('Reservas'));
    final card = find.byWidgetPredicate(
      (w) => w is TenantBookingCard && w.booking.id == bookingId,
    );
    await waitFor(tester, find.byType(TenantBookingCard));
    if (card.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        card,
        300,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tap(
      tester,
      find.descendant(of: card, matching: find.text('Confirmar Pago')),
    );
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Confirmar Pago'),
    );
    await tap(tester, find.byType(DropdownButtonFormField<String>));
    await tap(tester, find.text('Efectivo').last);
    await shot(tester, 'confirmar-pago');
    await tap(tester, confirm);
    await waitFor(tester, find.text('Pago confirmado exitosamente'));
    await back(tester);
    await waitFor(tester, find.text('Día a día'));
  }

  testWidgets('reporte de deudas: total sin contar dos veces', (tester) async {
    final errors = captureAppErrors();
    await startApp(tester);
    final fixture = await E2eFixture.create();
    num? originalBalance;

    Future<TestBooking> bookWithPendingPayment(Duration fromNow) async {
      final booking = await fixture.book(fromNow);
      originalBalance ??= await fixture.balance() + booking.price;
      await fixture.admin.call(
        'PATCH',
        '/tenant/bookings/${booking.id}/confirm',
        {'paymentStatus': 'pending'},
      );
      debugPrint('DATA: saldo est1=${await fixture.balance()}');
      return booking;
    }

    Object? failure;
    try {
      await login(tester, 'admin1', 'Día a día');
      await readDebts(tester, '0-inicial');

      final both = await bookWithPendingPayment(
        const Duration(days: 30, minutes: 13),
      );
      await readDebts(tester, '1-balance-y-pendiente');
      await confirmFromUi(tester, both.id);
      await readDebts(tester, '2-confirmado');

      final onlyPending = await bookWithPendingPayment(
        const Duration(days: 31, minutes: 17),
      );
      await fixture.admin.call(
        'PATCH',
        '/tenant/students/${fixture.studentId}/balance',
        {
          'amount': onlyPending.price,
          'type': 'add',
          'reason': 'prueba reporte deudas',
        },
      );
      debugPrint('DATA: saldo est1=${await fixture.balance()}');
      await readDebts(tester, '3-solo-pendiente');
      await confirmFromUi(tester, onlyPending.id);
      await readDebts(tester, '4-confirmado');
    } catch (error, stack) {
      failure = '$error\n$stack';
      debugPrint('FLOW-ERROR: $failure');
    } finally {
      await fixture.cleanUp();
      if (originalBalance != null) {
        await fixture.setBalance(originalBalance!);
        debugPrint('CLEAN: saldo final=${await fixture.balance()}');
      }
      final left = await fixture.admin.call(
        'GET',
        '/tenant/reports/debts?search=Estudiante%20Biosalud',
      );
      debugPrint('CLEAN: deudas est1=${left['summary']}', wrapWidth: 1000);
    }

    for (final mismatch in mismatches) {
      debugPrint('MISMATCH: $mismatch');
    }
    debugPrint('CHECK errores-de-app: ${errors.length}');
    await logout(tester);
    expect(failure, isNull);
    expect(mismatches, isEmpty);
  });
}
