import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tennis_management/core/utils/club_time.dart';
import 'package:tennis_management/features/owner_panel/domain/models/owner_models.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

const _baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://tenismanagment.onrender.com/api',
);

/// Spec 011 (panel del dueño): super admin con UI y API. Desactiva y reactiva
/// hacienda-el-carmen y deja siempre el club activo.
void main() {
  initE2eBinding();

  testWidgets('spec 011: panel del dueño', (tester) async {
    final errors = captureAppErrors();
    await startApp(tester);
    final owner = await ApiSession.signIn('super');
    final tenants =
        (await owner.call('GET', '/admin/tenants'))['tenants'] as List;
    final club = tenants.cast<Map>().firstWhere(
      (t) => '${t['slug']}'.contains('hacienda'),
    );
    final clubId = (club['id'] ?? club['_id']) as String;
    final clubName = club['name'] as String;
    String? leadId;
    String? scheduleId;
    final professor = await ApiSession.signIn('prof2', tenantId: clubId);
    final student = await ApiSession.signIn('est1', tenantId: clubId);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final leadClub = 'Club E2E $stamp';

    addTearDown(() async {
      for (final step in [
        () => owner.send('PATCH', '/admin/tenants/$clubId/activate'),
        () async {
          if (leadId != null) {
            await owner.send('PATCH', '/admin/leads/$leadId/status', {
              'status': 'descartado',
            });
          }
          return null;
        },
        () async {
          if (scheduleId != null) {
            await professor.send(
              'DELETE',
              '/professor-dashboard/schedules/$scheduleId',
            );
          }
          return null;
        },
      ]) {
        try {
          await step();
        } catch (error) {
          debugPrint('CLEAN-ERROR: $error');
        }
      }
      final after = await owner.send('GET', '/admin/tenants/$clubId');
      debugPrint('CLEAN: club activo=${after.body}');
    });

    await login(tester, 'super', 'Panel del dueño');
    expect(find.text('Mi Balance'), findsNothing);
    expect(find.text('Día a día'), findsNothing);
    await tap(tester, find.text('Clubes'));
    await waitFor(tester, find.text(clubName));
    await shot(tester, '01-clubes');

    await tester.enterText(find.byKey(const Key('tenant_search')), clubName);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await waitUntilGone(tester, find.text('Biosalud'));
    await waitFor(tester, find.widgetWithText(GlassListRow, clubName));
    expect(find.widgetWithText(GlassListRow, clubName), findsOneWidget);
    await shot(tester, '02-busqueda');

    final start = clubNow().add(const Duration(days: 40, minutes: 11));
    final slot = DateTime.utc(
      start.year,
      start.month,
      start.day,
      start.hour,
      start.minute,
    );
    final schedule = await professor
        .call('POST', '/professor-dashboard/schedules', {
          'date': slot.toIso8601String(),
          'startTime': slot.toIso8601String(),
          'endTime': slot.add(const Duration(hours: 1)).toIso8601String(),
          'tenantId': clubId,
        });
    scheduleId = schedule['id'] as String;

    final toggle = find.byKey(Key('tenant_switch_$clubId'));
    await tap(tester, toggle);
    expect(find.text('Desactivar club'), findsOneWidget);
    await shot(tester, '03-confirmar-desactivar');
    await tap(tester, find.widgetWithText(FilledButton, 'Desactivar'));
    await waitFor(tester, find.textContaining('Inactivo'));
    await shot(tester, '04-club-inactivo');
    final inactive = await owner.call('GET', '/admin/tenants/$clubId');
    debugPrint('CHECK club-inactivo: ${jsonEncode(inactive)}');
    expect(jsonEncode(inactive), contains('"isActive":false'));

    final blocked = await student.send(
      'POST',
      '/student-dashboard/book-lesson',
      {
        'scheduleId': scheduleId,
        'serviceType': 'individual_class',
        'price': 50000,
      },
    );
    debugPrint(
      'CHECK reserva-club-inactivo: ${blocked.status} ${blocked.body}',
    );
    expect(blocked.status, greaterThanOrEqualTo(400));

    await tap(tester, toggle);
    expect(find.text('Activar club'), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'Activar'));
    await waitFor(tester, find.textContaining('Activo ·'));
    await shot(tester, '05-club-reactivado');
    final active = await owner.call('GET', '/admin/tenants/$clubId');
    expect(jsonEncode(active), contains('"isActive":true'));

    final created = await http.post(
      Uri.parse('$_baseUrl/public/leads'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'clubName': leadClub,
        'contactName': 'Contacto E2E',
        'email': 'e2e$stamp@example.com',
        'phone': '3001234567',
      }),
    );
    expect(created.statusCode, 201);
    leadId = jsonDecode(created.body)['leadId'] as String;

    await tap(tester, find.text('Prospectos'));
    await waitFor(tester, find.text(leadClub));
    await shot(tester, '06-prospecto-nuevo');
    await tap(tester, find.byKey(Key('lead_status_$leadId')));
    await tap(
      tester,
      find.widgetWithText(PopupMenuItem<LeadStatus>, 'Contactado'),
    );
    await waitFor(
      tester,
      find.descendant(
        of: find.byKey(Key('lead_status_$leadId')),
        matching: find.text('Contactado'),
      ),
    );
    final leads = await owner.call('GET', '/admin/leads?status=contactado');
    expect(jsonEncode(leads), contains(leadId));
    await shot(tester, '07-prospecto-contactado');

    await tap(tester, find.text('Métricas'));
    await waitFor(tester, find.byKey(const Key('metric_collected')));
    expect(find.text('Cobrado'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
    await shot(tester, '08-metricas');

    await tap(tester, find.text('Auditoría'));
    await waitFor(tester, find.text('Club desactivado: $clubName'));
    expect(find.text('Club activado: $clubName'), findsWidgets);
    await shot(tester, '09-auditoria');

    final locked = ['leads', 'audit', 'metrics'];
    for (final user in ['est1', 'admin1']) {
      final session = await ApiSession.signIn(user);
      for (final path in locked) {
        final response = await session.send('GET', '/admin/$path');
        debugPrint('CHECK $user /admin/$path: ${response.status}');
        expect(response.status, 403);
      }
    }

    debugPrint('CHECK errores-de-app: ${errors.length}');
    expect(errors, isEmpty);
  });
}
