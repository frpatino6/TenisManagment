import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/utils/currency_utils.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/tenant_booking_card.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Spec 004 (cancelación y reembolsos) contra producción. Crea sus propias
/// reservas y al terminar deja saldo, centro activo y plazo como estaban.
void main() {
  initE2eBinding();

  const price = 50000;
  const studentBookings = 'Mis Reservas';

  Future<void> studentCancels(
    WidgetTester tester,
    TestBooking booking,
    String expectedMessage,
    String shotName,
  ) async {
    final cancel = find.widgetWithText(OutlinedButton, 'Cancelar');
    await waitFor(tester, cancel);
    final time = '${booking.time} - ';
    if (find.textContaining(time).evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        find.textContaining(time),
        250,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(find.textContaining(time).first);
    await wait(tester, 1);
    await tap(tester, inCardWith(time, cancel));
    await waitFor(tester, find.text(expectedMessage));
    await shot(tester, '$shotName-aviso');
    await tap(tester, find.text('Sí, cancelar'));
    await waitFor(tester, find.textContaining('Reserva cancelada'));
    await shot(tester, '$shotName-resultado');
    await wait(tester, 3);
  }

  testWidgets('spec 004: cancelación y reembolsos por rol', (tester) async {
    final errors = captureAppErrors();
    await startApp(tester);
    final fixture = await E2eFixture.create();
    addTearDown(fixture.cleanUp);

    final outside = await fixture.book(
      const Duration(days: 5, minutes: 7),
      paid: true,
    );
    final inside = await fixture.book(
      const Duration(hours: 9, minutes: 13),
      paid: true,
    );
    final byProfessor = await fixture.book(
      const Duration(days: 6, minutes: 23),
      paid: true,
    );
    final byAdmin = await fixture.book(const Duration(hours: 11), paid: true);
    await fixture.setBalance(0);

    await login(tester, 'est1', 'Mi Balance');
    await tap(tester, find.text(studentBookings));
    var before = await fixture.balance();
    await studentCancels(
      tester,
      outside,
      'Se devolverán ${CurrencyUtils.format(price.toDouble())} a tu saldo del club',
      '01-alumno-fuera-plazo',
    );
    expect(await fixture.status(outside), 'cancelled');
    expect(await fixture.balance() - before, price);
    debugPrint('CHECK alumno-fuera-de-plazo-devuelve: OK');

    before = await fixture.balance();
    await studentCancels(
      tester,
      inside,
      'Faltan menos de 24 horas: no hay devolución',
      '02-alumno-dentro-plazo',
    );
    expect(await fixture.status(inside), 'cancelled');
    expect(await fixture.balance() - before, 0);
    debugPrint('CHECK alumno-dentro-de-plazo-no-devuelve: OK');

    final again = await fixture.student.send(
      'POST',
      '/student-dashboard/bookings/${inside.id}/cancel',
      {},
    );
    expect(again.status, 409);
    debugPrint('CHECK cancelar-dos-veces-409: OK');
    await logout(tester);

    await login(tester, 'prof1', 'Cobrado total');
    before = await fixture.balance();
    await tester.ensureVisible(find.byIcon(Icons.chevron_right).first);
    final today = DateTime.now();
    final days = DateTime.utc(
      byProfessor.start.year,
      byProfessor.start.month,
      byProfessor.start.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    for (var i = 0; i < days; i++) {
      await tap(tester, find.byIcon(Icons.chevron_right));
    }
    final cancelClass = find.byTooltip('Cancelar reserva');
    await waitFor(tester, cancelClass);
    expect(cancelClass, findsOneWidget);
    await shot(tester, '03-profesor-clase');
    await tap(tester, cancelClass);
    await waitFor(
      tester,
      find.textContaining('se devolverá a su saldo del club'),
    );
    await shot(tester, '04-profesor-aviso');
    await tap(tester, find.widgetWithText(FilledButton, 'Cancelar Reserva'));
    await waitFor(tester, find.textContaining('Reserva cancelada'));
    await shot(tester, '05-profesor-resultado');
    expect(await fixture.status(byProfessor), 'cancelled');
    expect(await fixture.balance() - before, price);
    debugPrint('CHECK profesor-devuelve-todo: OK');
    await logout(tester);

    await login(tester, 'admin1', 'Accesos Rápidos');
    before = await fixture.balance();
    await tap(tester, find.text('Reservas'));
    final card = find.byWidgetPredicate(
      (w) => w is TenantBookingCard && w.booking.id == byAdmin.id,
    );
    await waitFor(tester, find.byType(TenantBookingCard));
    if (card.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        card,
        300,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(card);
    await wait(tester, 1);
    await tester.tapAt(tester.getTopLeft(card) + const Offset(60, 30));
    await waitFor(tester, find.text('Detalles de Reserva'));
    await tap(tester, find.widgetWithText(ElevatedButton, 'Cancelar Reserva'));
    await waitFor(tester, find.text('Sí, Cancelar'));
    await shot(tester, '06-admin-aviso');
    await tap(tester, find.text('Sí, Cancelar'));
    await waitFor(tester, find.text('Reserva cancelada exitosamente'));
    await shot(tester, '07-admin-resultado');
    expect(await fixture.status(byAdmin), 'cancelled');
    expect(await fixture.balance() - before, price);
    debugPrint('CHECK admin-devuelve-todo: OK');

    await back(tester);
    await waitFor(tester, find.text('Accesos Rápidos'));
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 2000),
    );
    await wait(tester, 2);
    await tap(tester, find.text('Configurar Centro'));
    await tap(tester, find.text('Cancelaciones'));
    final field = find.byWidgetPredicate(
      (w) =>
          w is TextField &&
          (w.decoration?.helperText?.contains('Entre 2 y 72') ?? false),
    );
    await waitFor(tester, field);
    await tester.ensureVisible(field);
    await tester.enterText(field, '100');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 1);
    await tap(tester, find.text('Guardar'));
    await waitFor(tester, find.text('Debe estar entre 2 y 72 horas'));
    await shot(tester, '08-admin-plazo-fuera-de-rango');
    await tap(tester, field);
    await tester.enterText(field, '48');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 1);
    await tap(tester, find.text('Guardar'));
    await waitFor(tester, find.text('Configuración guardada exitosamente'));
    await shot(tester, '09-admin-plazo-48');
    final saved = await fixture.admin.call('GET', '/tenant/me');
    expect(saved['config']['cancellationPolicy']['windowHours'], 48);
    final later = await fixture.book(const Duration(hours: 30, minutes: 3));
    final preview = await fixture.student.call(
      'GET',
      '/student-dashboard/bookings/${later.id}/cancellation-preview',
    );
    final data = preview['data'] ?? preview;
    expect(data['windowHours'], 48);
    expect(data['withinWindow'], false);
    debugPrint('CHECK plazo-48-aplicado: OK');

    final started = await fixture.book(const Duration(hours: -1, minutes: -5));
    final rejected = await fixture.student.send(
      'POST',
      '/student-dashboard/bookings/${started.id}/cancel',
      {},
    );
    expect(rejected.status, 409);
    debugPrint('CHECK alumno-reserva-empezada-409: OK');

    final wallClock = DateTime.now();
    final soon = await fixture.book(
      wallClock.timeZoneOffset + const Duration(hours: 2),
    );
    final soonPreview = await fixture.student.call(
      'GET',
      '/student-dashboard/bookings/${soon.id}/cancellation-preview',
    );
    debugPrint(
      'CHECK zona-horaria: clase ${soon.time} hora local (en 2h) -> '
      '${soonPreview['data'] ?? soonPreview}',
    );

    debugPrint('CHECK errores-de-app: ${errors.length}');
    expect(errors, isEmpty);
  });
}
