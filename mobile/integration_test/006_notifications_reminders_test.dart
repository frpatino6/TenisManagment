import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tennis_management/core/utils/currency_utils.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Spec 006 (avisos y recordatorios) contra backend local con JOBS_SECRET
/// configurado (sin SMTP el correo va a log y cuenta como enviado). Ejecución
/// en emulador Android:
/// cd mobile && flutter test integration_test/006_notifications_reminders_test.dart --flavor prod -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:3000/api --dart-define=TEST_USER_PASSWORD=`<contraseña>` --dart-define=JOBS_SECRET=`<mismo JOBS_SECRET del backend local>`
const _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://tenismanagment.onrender.com/api',
);
const _jobsSecret = String.fromEnvironment('JOBS_SECRET');
final Uri _jobsUrl = Uri.parse(
  _apiBaseUrl.replaceFirst(RegExp(r'/api/?$'), '/internal/jobs/send-reminders'),
);

void main() {
  initE2eBinding();

  Future<({int status, dynamic body})> callJob({
    required bool withSecret,
  }) async {
    final response = await http.post(
      _jobsUrl,
      headers: withSecret ? {'x-jobs-secret': _jobsSecret} : {},
    );
    return (
      status: response.statusCode,
      body: response.body.isEmpty ? null : jsonDecode(response.body),
    );
  }

  Future<void> cancelFromUi(
    WidgetTester tester,
    TestBooking booking, {
    String? dialogText,
    required String avisoShot,
    required String resultadoShot,
  }) async {
    final cancel = find.widgetWithText(TextButton, 'Cancelar');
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
    if (dialogText != null) {
      await waitFor(tester, find.text(dialogText));
    } else {
      await waitFor(tester, find.text('Sí, cancelar'));
    }
    await shot(tester, avisoShot);
    await tap(tester, find.text('Sí, cancelar'));
    await waitFor(tester, find.textContaining('Reserva cancelada'));
    await shot(tester, resultadoShot);
    await wait(tester, 3);
  }

  testWidgets('spec 006: cancelaciones y recordatorio 24h', (tester) async {
    expect(
      _jobsSecret,
      isNotEmpty,
      reason: 'Pasar --dart-define=JOBS_SECRET=<secreto del backend local>',
    );
    final errors = captureAppErrors();
    await startApp(tester);
    final fixture = await E2eFixture.create();
    addTearDown(fixture.cleanUp);

    final baseline = await callJob(withSecret: true);
    debugPrint('DATA: baseline ${baseline.status} ${baseline.body}');

    final outside = await fixture.book(
      const Duration(days: 5, minutes: 7),
      paid: true,
    );
    final cancelledSoon = await fixture.book(
      const Duration(hours: 23, minutes: 17),
      paid: true,
    );
    final reminder = await fixture.book(
      const Duration(hours: 23, minutes: 33),
      paid: true,
    );
    expect(outside.time, isNot(cancelledSoon.time));
    expect(outside.time, isNot(reminder.time));
    expect(cancelledSoon.time, isNot(reminder.time));

    await login(tester, 'est1', 'Mi Balance');
    await tap(tester, find.text('Mis Reservas'));
    await shot(tester, '01-alumno-mis-reservas');

    var before = await fixture.balance();
    await cancelFromUi(
      tester,
      outside,
      dialogText:
          'Se devolverán ${CurrencyUtils.format(outside.price.toDouble())} '
          'a tu saldo del club',
      avisoShot: '02-alumno-aviso-devolucion',
      resultadoShot: '03-alumno-cancelada-devolucion',
    );
    expect(await fixture.status(outside), 'cancelled');
    expect(await fixture.balance() - before, outside.price);
    debugPrint('CHECK alumno-cancelacion-con-devolucion: OK');

    before = await fixture.balance();
    await cancelFromUi(
      tester,
      cancelledSoon,
      avisoShot: '04-alumno-aviso-sin-devolucion',
      resultadoShot: '05-alumno-cancelada-antes-recordatorio',
    );
    expect(await fixture.status(cancelledSoon), 'cancelled');
    expect(await fixture.balance(), before);
    debugPrint('CHECK alumno-cancelacion-sin-devolucion: OK');

    final anonymous = await callJob(withSecret: false);
    expect(anonymous.status, 401);
    expect((anonymous.body as Map)['success'], false);
    debugPrint('CHECK job-sin-secreto-401: OK');

    final sent = await callJob(withSecret: true);
    expect(sent.status, 200);
    expect((sent.body as Map)['success'], true);
    final counts = ((sent.body as Map)['data'] ?? sent.body) as Map;
    expect(counts['selected'], 1);
    expect(counts['claimed'], 1);
    expect(counts['sent'], 1);
    expect(counts['failed'], 0);
    expect(counts['skipped'], 0);
    debugPrint('DATA: recordatorio $counts');
    debugPrint('CHECK recordatorio-24h-enviado: OK');

    final again = await callJob(withSecret: true);
    expect(again.status, 200);
    final againCounts = ((again.body as Map)['data'] ?? again.body) as Map;
    expect(againCounts['selected'], 0);
    expect(againCounts['claimed'], 0);
    expect(againCounts['sent'], 0);
    debugPrint('DATA: repeticion $againCounts');
    debugPrint('CHECK recordatorio-sin-duplicados: OK');

    await logout(tester);
    await login(tester, 'est1', 'Mi Balance');
    await tap(tester, find.text('Mis Reservas'));
    await wait(tester, 5);
    final reminderTime = find.textContaining('${reminder.time} - ');
    await waitFor(tester, reminderTime);
    await shot(tester, '06-alumno-reserva-recordada');
    debugPrint('CHECK reserva-recordada-visible: OK');

    debugPrint('CHECK errores-de-app: ${errors.length}');
    expect(errors, isEmpty);
  });
}
