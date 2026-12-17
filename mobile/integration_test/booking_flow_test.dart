import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Cambio de club, reserva de cancha y reserva de clase contra producción. Al
/// terminar cancela lo reservado, borra el horario, deja el saldo de est1 en 0
/// y restaura el centro activo.
void main() {
  initE2eBinding();

  const otherClub = 'Carmen';

  Future<void> changeClub(WidgetTester tester, String name) async {
    await tap(tester, find.byType(DropdownButtonFormField<String>));
    await tap(tester, find.textContaining(name).last);
    await waitFor(tester, find.textContaining('Centro cambiado a'));
    expect(find.textContaining(name), findsWidgets);
    await wait(tester, 4);
  }

  Future<void> pickDate(WidgetTester tester, DateTime date) async {
    await tap(tester, find.text('Selecciona una fecha'));
    final dialog = find.byType(DatePickerDialog);
    Finder inDialog(Finder finder) =>
        find.descendant(of: dialog, matching: finder);
    if (date.month != DateTime.now().month) {
      await tap(tester, inDialog(find.byIcon(Icons.chevron_right)));
    }
    await tap(tester, inDialog(find.text('${date.day}')));
    await tap(tester, inDialog(find.byType(TextButton)).last);
  }

  String clock(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${time.hour >= 12 ? 'PM' : 'AM'}';
  }

  testWidgets('reservas: cambio de club, cancha y clase', (tester) async {
    final errors = captureAppErrors();
    await startApp(tester);
    final fixture = await E2eFixture.create();
    addTearDown(fixture.cleanUp);
    await fixture.trackUiBookings();
    await fixture.setBalance(500000);
    final schedule = await fixture.createSchedule(
      const Duration(days: 8, minutes: 37),
    );
    final professors = await fixture.student.call(
      'GET',
      '/student-dashboard/professors',
    );
    final professor =
        (professors['items'] as List).firstWhere(
              (item) => item['email'] == 'prof1@tennis.test',
            )['name']
            as String;

    await login(tester, 'est1', 'Mi Balance');
    await tap(tester, find.text('Reservar Cancha'));
    await changeClub(tester, otherClub);
    await shot(tester, '01-otro-club');
    await changeClub(tester, fixture.tenantName);
    debugPrint('CHECK cambio-de-club: OK');

    await tap(tester, find.textContaining('/hora'));
    await pickDate(tester, DateTime.now().add(const Duration(days: 7)));
    await tap(tester, find.byType(FilterChip));
    await tap(tester, find.text('Confirmar Reserva'));
    await waitFor(tester, find.text('Reserva realizada exitosamente'));
    await shot(tester, '02-cancha-reservada');
    var created = await fixture.newBookings();
    expect(created, hasLength(1));
    expect(created.single['serviceType'], 'court_rental');
    debugPrint('CHECK reserva-de-cancha: OK');

    await waitFor(tester, find.text('Mi Balance'));
    await wait(tester, 4);
    await tap(tester, find.text('Reservar Clase'));
    await tap(tester, find.text(professor));
    final time = RegExp('^${clock(schedule.start)} - ');
    await waitFor(tester, find.textContaining(time));
    await tester.ensureVisible(find.textContaining(time).first);
    await wait(tester, 1);
    await tap(tester, inCardWith(time, find.text('Reservar')));
    await waitFor(tester, find.text('¡Clase reservada exitosamente!'));
    await shot(tester, '03-clase-reservada');
    created = await fixture.newBookings();
    expect(created, hasLength(2));
    expect(
      created.map((item) => item['schedule']['id']),
      contains(schedule.id),
    );
    debugPrint('CHECK reserva-de-clase: OK');

    debugPrint('CHECK errores-de-app: ${errors.length}');
    expect(errors, isEmpty);
  });
}
