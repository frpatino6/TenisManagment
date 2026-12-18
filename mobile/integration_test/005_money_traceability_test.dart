import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/professor/presentation/widgets/earnings_widget.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/tenant_booking_card.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Spec 005 (trazabilidad de dinero) contra producción. Crea su propia reserva
/// pendiente de cobro y la limpia al terminar.
const _note = 'nota prueba 005';

void main() {
  initE2eBinding();

  Future<void> adminFlow(WidgetTester tester, String bookingId) async {
    await login(tester, 'admin1', 'Accesos Rápidos');
    await tap(tester, find.text('Estudiantes'));
    await tap(tester, find.text('Estudiante Biosalud'));
    await tap(tester, find.text('Ajustar'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monto'),
      '10000',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tap(tester, find.text('Confirmar'));
    expect(find.textContaining('Escribe un motivo'), findsOneWidget);
    await shot(tester, '01-ajuste-sin-motivo');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Motivo'),
      'prueba spec 005',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tap(tester, find.text('Confirmar'));
    await waitFor(tester, find.text('Balance actualizado'));
    await shot(tester, '02-ajuste-con-motivo');
    await tap(tester, find.text('Ver movimientos'));
    await waitFor(tester, find.textContaining('prueba spec 005'));
    await shot(tester, '03-admin-movimientos');
    await back(tester);
    await back(tester);
    await back(tester);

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
    final dialog = find.byType(AlertDialog);
    final confirm = find.descendant(
      of: dialog,
      matching: find.widgetWithText(FilledButton, 'Confirmar Pago'),
    );
    await tap(tester, confirm);
    expect(find.text('Selecciona el método de pago'), findsOneWidget);
    await shot(tester, '04-cobro-sin-metodo');
    await tap(tester, find.byType(DropdownButtonFormField<String>));
    await tap(tester, find.text('Efectivo').last);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nota (opcional)'),
      _note,
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester);
    await shot(tester, '05-cobro-con-metodo');
    await tap(tester, confirm);
    await waitFor(tester, find.text('Pago confirmado exitosamente'));
    await shot(tester, '06-cobro-confirmado');
    await back(tester);
    await waitFor(tester, find.text('Accesos Rápidos'));
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 500),
    );
    await wait(tester, 6);
    await tester.ensureVisible(find.text('Saldo a favor de alumnos'));
    await shot(tester, '07-admin-metricas');
    await logout(tester);
  }

  testWidgets('spec 005: ajuste, cobro e historial por rol', (tester) async {
    final errors = captureAppErrors();
    await startApp(tester);
    final fixture = await E2eFixture.create();
    addTearDown(fixture.cleanUp);
    final booking = await fixture.book(const Duration(days: 30, minutes: 7));
    await adminFlow(tester, booking.id);

    await login(tester, 'est1', 'Mi Balance');
    await tap(tester, find.byIcon(Icons.account_circle_outlined));
    await tap(tester, find.text('Cambiar Centro'));
    await tap(tester, find.text('Biosalud'));
    await waitFor(tester, find.text('Mi Balance'));
    await wait(tester, 4);
    await tap(tester, find.text('Mi Balance'));
    await waitFor(tester, find.text('Ver movimientos'));
    await shot(tester, '08-alumno-mi-balance');
    await tap(tester, find.text('Ver movimientos'));
    await waitFor(tester, find.textContaining('prueba spec 005'));
    await shot(tester, '09-alumno-movimientos');
    debugPrint(
      'CHECK alumno-sin-nota: ${find.textContaining(_note).evaluate().isEmpty}',
    );
    debugPrint(
      'CHECK alumno-sin-admin: ${find.textContaining('Hecho por').evaluate().isEmpty}',
    );
    await logout(tester);

    await login(tester, 'prof1', 'Cobrado total');
    await tester.ensureVisible(find.byType(EarningsWidget));
    await shot(tester, '10-profesor-cobrado');
    await tester.ensureVisible(find.text('De la semana'));
    await shot(tester, '11-profesor-por-cobrar');
    await logout(tester);

    debugPrint('CHECK errores-de-app: ${errors.length}');
    expect(errors, isEmpty);
  });
}
