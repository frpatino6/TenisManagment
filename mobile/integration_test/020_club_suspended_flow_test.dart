import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/student/presentation/widgets/booking_row.dart';
import 'package:tennis_management/core/utils/club_time.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Spec 020 (suspensión de club): super admin suspende y reactiva
/// hacienda-el-carmen; alumno y profesor de ese club quedan en solo lectura y
/// el club activo biosalud sigue operando. Deja siempre el club activo.
void main() {
  initE2eBinding();

  const suspendedMessage = 'Este club está suspendido temporalmente';
  const suspendedCode = 'TENANT_SUSPENDED';
  const readOnlyMessage =
      'Este club está suspendido temporalmente. Solo puedes consultar la información.';
  const actionsDisabledMessage =
      'Este club está suspendido temporalmente. No puedes reservar, pagar ni modificar horarios.';
  const scheduleReadOnlyMessage =
      'Este club está suspendido temporalmente. Tu agenda está en solo lectura.';
  const suspendedLabel = 'club suspendido';
  const price = 50000;

  void expectSuspended(({int status, dynamic body}) response, String label) {
    debugPrint('CHECK $label: ${response.status} ${jsonEncode(response.body)}');
    expect(response.status, 403, reason: label);
    expect(response.body, isA<Map>(), reason: label);
    expect(response.body['success'], false, reason: label);
    expect(response.body['message'], suspendedMessage, reason: label);
    expect(response.body['code'], suspendedCode, reason: label);
  }

  Future<void> tryStep(String label, Future<Object?> Function() action) async {
    try {
      final result = await action();
      if (result is ({int status, dynamic body})) {
        debugPrint('CLEAN: $label -> ${result.status}');
      } else {
        debugPrint('CLEAN: $label');
      }
    } catch (error) {
      debugPrint('CLEAN-ERROR: $label: $error');
    }
  }

  testWidgets('spec 020: suspensión de club en solo lectura', (tester) async {
    final errors = captureAppErrors();
    Object? failure;
    await startApp(tester);

    final superAdmin = await ApiSession.signIn('super');
    final tenants =
        (await superAdmin.call('GET', '/admin/tenants'))['tenants'] as List;
    final club = tenants.cast<Map>().firstWhere(
      (tenant) => '${tenant['slug']}'.contains('hacienda'),
    );
    final clubId = (club['id'] ?? club['_id']) as String;
    final clubName = club['name'] as String;
    final bioClub = tenants.cast<Map>().firstWhere(
      (tenant) => '${tenant['slug']}'.contains('biosalud'),
    );
    final bioId = (bioClub['id'] ?? bioClub['_id']) as String;
    final bioName = bioClub['name'] as String;

    final est1 = await ApiSession.signIn('est1');
    final prof2 = await ApiSession.signIn('prof2');
    final admin2 = await ApiSession.signIn('admin2', tenantId: clubId);
    final prof1 = await ApiSession.signIn('prof1', tenantId: bioId);
    final admin1 = await ApiSession.signIn('admin1', tenantId: bioId);

    Future<String?> activeTenant(ApiSession session, String role) async {
      final response = await session.send(
        'GET',
        '/$role-dashboard/active-tenant',
      );
      final body = response.body;
      return response.status == 200 && body is Map
          ? body['tenantId'] as String?
          : null;
    }

    Future<({int status, dynamic body})> waitTenantProbe({
      required bool suspended,
    }) async {
      est1.tenantId = clubId;
      final deadline = DateTime.now().add(const Duration(seconds: 80));
      bool sawSuspended(({int status, dynamic body}) response) =>
          response.status == 403 &&
          response.body is Map &&
          response.body['code'] == suspendedCode;
      var response = await est1.send('POST', '/payments/init', {});
      while (suspended != sawSuspended(response) &&
          DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(seconds: 2));
        response = await est1.send('POST', '/payments/init', {});
      }
      expect(
        sawSuspended(response),
        suspended,
        reason:
            'sondeo de estado del club: ${response.status} '
            '${jsonEncode(response.body)}',
      );
      return response;
    }

    Future<({String id, DateTime start})> createSchedule(
      ApiSession session,
      String tenantId,
      Duration fromNow,
    ) async {
      final target = clubNow().add(fromNow);
      final start = DateTime.utc(
        target.year,
        target.month,
        target.day,
        target.hour,
        target.minute,
      );
      final schedule = await session
          .call('POST', '/professor-dashboard/schedules', {
            'date': start.toIso8601String(),
            'startTime': start.toIso8601String(),
            'endTime': start.add(const Duration(hours: 1)).toIso8601String(),
            'tenantId': tenantId,
          });
      return (id: schedule['id'] as String, start: start);
    }

    Future<String> bookLesson(ApiSession session, String scheduleId) async {
      final created = await session.call(
        'POST',
        '/student-dashboard/book-lesson',
        {
          'scheduleId': scheduleId,
          'serviceType': 'individual_class',
          'price': price,
        },
      );
      return created['id'] as String;
    }

    final estOriginalActive = await activeTenant(est1, 'student');
    final prof2OriginalActive = await activeTenant(prof2, 'professor');
    prof2.tenantId = clubId;

    String? studentId;
    num? originalHacBalance;
    num? originalBioBalance;
    String? hacSchedule1Id;
    String? hacSchedule2Id;
    String? hacBooking1Id;
    String? hacBooking2Id;
    String? bioScheduleId;
    String? bioBookingId;

    var cleaned = false;
    Future<void> cleanup() async {
      if (cleaned) return;
      cleaned = true;
      await tryStep(
        'reactivar club',
        () => superAdmin.send('PATCH', '/admin/tenants/$clubId/activate'),
      );
      await tryStep('esperar club activo', () async {
        await waitTenantProbe(suspended: false);
        return null;
      });
      for (final id in [hacBooking1Id, hacBooking2Id]) {
        if (id == null) continue;
        await tryStep('cancelar reserva hacienda $id', () {
          admin2.tenantId = clubId;
          return admin2.send('PATCH', '/tenant/bookings/$id/cancel', {});
        });
      }
      if (studentId != null && originalHacBalance != null) {
        await tryStep('restaurar saldo hacienda', () {
          admin2.tenantId = clubId;
          return admin2.send('PATCH', '/tenant/students/$studentId/balance', {
            'amount': originalHacBalance,
            'type': 'set',
            'reason': 'limpieza test e2e 020',
          });
        });
      }
      for (final id in [hacSchedule1Id, hacSchedule2Id]) {
        if (id == null) continue;
        await tryStep('borrar horario hacienda $id', () {
          prof2.tenantId = clubId;
          return prof2.send('DELETE', '/professor-dashboard/schedules/$id');
        });
      }
      if (bioBookingId != null) {
        await tryStep('cancelar reserva biosalud', () {
          admin1.tenantId = bioId;
          return admin1.send(
            'PATCH',
            '/tenant/bookings/$bioBookingId/cancel',
            {},
          );
        });
      }
      if (studentId != null && originalBioBalance != null) {
        await tryStep('restaurar saldo biosalud', () {
          admin1.tenantId = bioId;
          return admin1.send('PATCH', '/tenant/students/$studentId/balance', {
            'amount': originalBioBalance,
            'type': 'set',
            'reason': 'limpieza test e2e 020',
          });
        });
      }
      if (bioScheduleId != null) {
        await tryStep('borrar horario biosalud', () {
          prof1.tenantId = bioId;
          return prof1.send(
            'DELETE',
            '/professor-dashboard/schedules/$bioScheduleId',
          );
        });
      }
      if (estOriginalActive != null) {
        await tryStep('restaurar centro activo alumno', () {
          est1.tenantId = null;
          return est1.send('POST', '/student-dashboard/active-tenant', {
            'tenantId': estOriginalActive,
          });
        });
      }
      if (prof2OriginalActive != null) {
        await tryStep('restaurar centro activo profesor', () {
          prof2.tenantId = null;
          return prof2.send('POST', '/professor-dashboard/active-tenant', {
            'tenantId': prof2OriginalActive,
          });
        });
      }
      await tryStep('estado final del club', () async {
        final after = await superAdmin.send('GET', '/admin/tenants/$clubId');
        debugPrint('CLEAN: club activo=${after.body}');
        return null;
      });
    }

    addTearDown(cleanup);

    Future<void> openTenantList(WidgetTester tester) async {
      await tap(tester, find.byIcon(Icons.account_circle_outlined));
      await tap(tester, find.text('Cambiar Centro'));
      await waitFor(tester, find.text(clubName));
    }

    Future<void> selectTenant(WidgetTester tester, String name) async {
      await tap(tester, find.text(name));
      await waitFor(tester, find.text('Acciones Rápidas'));
      await wait(tester, 3);
    }

    try {
      est1.tenantId = clubId;
      final estMe = await est1.call('GET', '/student-dashboard/me');
      studentId = estMe['id'] as String;
      originalHacBalance =
          (await admin2.call('GET', '/tenant/students/$studentId'))['balance']
              as num;

      est1.tenantId = bioId;
      originalBioBalance =
          (await admin1.call('GET', '/tenant/students/$studentId'))['balance']
              as num;

      est1.tenantId = null;
      await est1.call('POST', '/student-dashboard/active-tenant', {
        'tenantId': bioId,
      });
      await prof2.call('POST', '/professor-dashboard/active-tenant', {
        'tenantId': clubId,
      });

      admin2.tenantId = clubId;
      await admin2.call('PATCH', '/tenant/students/$studentId/balance', {
        'amount': price * 3,
        'type': 'set',
        'reason': 'preparacion test e2e 020',
      });
      hacSchedule1Id = (await createSchedule(
        prof2,
        clubId,
        const Duration(days: 33, minutes: 11),
      )).id;
      est1.tenantId = clubId;
      hacBooking1Id = await bookLesson(est1, hacSchedule1Id);
      debugPrint('DATA: reserva hacienda $hacBooking1Id');

      final suspended = await superAdmin.send(
        'PATCH',
        '/admin/tenants/$clubId/deactivate',
      );
      expect(suspended.status, 200);
      expect(suspended.body['isActive'], false);
      final inactive = await superAdmin.call('GET', '/admin/tenants/$clubId');
      expect(jsonEncode(inactive), contains('"isActive":false'));
      debugPrint('CHECK club-suspendido: OK');

      await waitTenantProbe(suspended: true);

      est1.tenantId = clubId;
      final studentMe = await est1.send('GET', '/student-dashboard/me');
      expect(studentMe.status, 200);
      final bookings = await est1.send('GET', '/student-dashboard/bookings');
      expect(bookings.status, 200);
      expect(jsonEncode(bookings.body), contains(hacBooking1Id));
      final beforeCount = (bookings.body['items'] as List).length;
      final paymentHistory = await est1.send(
        'GET',
        '/student-dashboard/payments/history',
      );
      expect(paymentHistory.status, 200);
      final balanceMovements = await est1.send(
        'GET',
        '/student-dashboard/balance-movements',
      );
      expect(balanceMovements.status, 200);
      est1.tenantId = null;
      final myTenants = await est1.send('GET', '/student-dashboard/tenants');
      expect(myTenants.status, 200);
      final clubTenant = (myTenants.body['items'] as List)
          .cast<Map>()
          .firstWhere((item) => '${item['id'] ?? item['tenantId']}' == clubId);
      expect(clubTenant['tenantActive'], false);
      est1.tenantId = clubId;
      debugPrint('CHECK alumno-lectura-suspendido: OK');

      expectSuspended(
        await est1.send('POST', '/student-dashboard/book-lesson', {
          'scheduleId': hacSchedule1Id,
          'serviceType': 'individual_class',
          'price': price,
        }),
        'alumno-reservar-clase',
      );
      expectSuspended(
        await est1.send('POST', '/student-dashboard/book-court', {
          'courtId': '000000000000000000000000',
          'startTime': clubNow()
              .add(const Duration(days: 34, minutes: 21))
              .toIso8601String(),
          'endTime': clubNow()
              .add(const Duration(days: 34, minutes: 81))
              .toIso8601String(),
        }),
        'alumno-reservar-cancha',
      );
      expectSuspended(
        await est1.send(
          'POST',
          '/student-dashboard/bookings/$hacBooking1Id/cancel',
          {},
        ),
        'alumno-cancelar-reserva',
      );
      expectSuspended(
        await est1.send('POST', '/payments/init', {'amount': price}),
        'alumno-iniciar-pago',
      );
      final afterBookings = await est1.call(
        'GET',
        '/student-dashboard/bookings',
      );
      expect((afterBookings['items'] as List).length, beforeCount);
      debugPrint('CHECK alumno-escrituras-403: OK');

      final profMe = await prof2.send('GET', '/professor-dashboard/me');
      expect(profMe.status, 200);
      final profSchedules = await prof2.send(
        'GET',
        '/professor-dashboard/schedules',
      );
      expect(profSchedules.status, 200);
      expect(jsonEncode(profSchedules.body), contains(hacSchedule1Id));
      expectSuspended(
        await prof2.send('POST', '/professor-dashboard/schedules', {
          'date': clubNow()
              .add(const Duration(days: 34, minutes: 27))
              .toIso8601String(),
          'startTime': clubNow()
              .add(const Duration(days: 34, minutes: 27))
              .toIso8601String(),
          'endTime': clubNow()
              .add(const Duration(days: 34, minutes: 87))
              .toIso8601String(),
          'tenantId': clubId,
        }),
        'profesor-crear-horario',
      );
      debugPrint('CHECK profesor-lectura-escritura-403: OK');

      admin1.tenantId = bioId;
      await admin1.call('PATCH', '/tenant/students/$studentId/balance', {
        'amount': price * 2,
        'type': 'set',
        'reason': 'preparacion test e2e 020',
      });
      bioScheduleId = (await createSchedule(
        prof1,
        bioId,
        const Duration(days: 34, minutes: 21),
      )).id;
      est1.tenantId = bioId;
      bioBookingId = await bookLesson(est1, bioScheduleId);
      debugPrint('CHECK biosalud-activo-durante-suspension: OK');

      await login(tester, 'est1', 'Mi Balance');
      await openTenantList(tester);
      final clubTile = find.ancestor(
        of: find.text(clubName),
        matching: find.byType(GlassListRow),
      );
      expect(
        find.descendant(of: clubTile, matching: find.text(suspendedLabel)),
        findsOneWidget,
      );
      await shot(tester, '01-alumno-lista-club-suspendido');
      await selectTenant(tester, clubName);
      await tap(tester, find.text('Mi Balance'));
      await waitFor(tester, find.text(readOnlyMessage));
      expect(find.text('Reservar Nueva Clase'), findsNothing);
      expect(find.text('Recargar Saldo'), findsNothing);
      expect(find.text('Ver movimientos'), findsOneWidget);
      expect(find.text('Ver Mis Reservas'), findsOneWidget);
      await shot(tester, '02-alumno-saldo-solo-lectura');
      await tap(tester, find.text('Ver movimientos'));
      await waitFor(tester, find.text('Movimientos de saldo'));
      await shot(tester, '03-alumno-movimientos');
      await back(tester);
      await waitFor(tester, find.text(readOnlyMessage));
      await back(tester);
      await waitFor(tester, find.text('Acciones Rápidas'));

      await tap(tester, find.text('Mis Reservas'));
      await waitFor(tester, find.text('Próximas'));
      await waitFor(tester, find.text(readOnlyMessage));
      await waitFor(tester, find.byType(BookingRow));
      expect(find.text('Cancelar'), findsNothing);
      await shot(tester, '04-alumno-reservas-solo-lectura');
      await tap(tester, find.text('Historial'));
      await wait(tester, 3);
      await shot(tester, '05-alumno-historial');
      await back(tester);
      await waitFor(tester, find.text('Acciones Rápidas'));

      await tap(tester, find.text('Reservar Clase'));
      await waitFor(tester, find.text(actionsDisabledMessage));
      await shot(tester, '06-alumno-reservar-deshabilitado');
      await back(tester);
      await waitFor(tester, find.text('Acciones Rápidas'));

      await openTenantList(tester);
      final activeTile = find.ancestor(
        of: find.text(bioName),
        matching: find.byType(GlassListRow),
      );
      expect(
        find.descendant(of: activeTile, matching: find.text(suspendedLabel)),
        findsNothing,
      );
      await selectTenant(tester, bioName);
      await tap(tester, find.text('Mi Balance'));
      await waitFor(tester, find.text('Reservar Nueva Clase'));
      expect(find.textContaining(suspendedMessage), findsNothing);
      await shot(tester, '07-alumno-biosalud-normal');
      await back(tester);
      await waitFor(tester, find.text('Acciones Rápidas'));
      await logout(tester);

      await login(tester, 'prof2', 'Panel del Profesor');
      await waitFor(tester, find.text(scheduleReadOnlyMessage));
      expect(find.text('Crear Horario'), findsNothing);
      await shot(tester, '08-profesor-agenda-solo-lectura');
      await tap(tester, find.text('Mis Horarios'));
      await waitFor(tester, find.text(scheduleReadOnlyMessage));
      expect(find.text('Bloquear'), findsNothing);
      expect(find.text('Eliminar'), findsNothing);
      await shot(tester, '09-profesor-horarios-solo-lectura');
      await back(tester);
      await waitFor(tester, find.text('Panel del Profesor'));
      await logout(tester);

      final reactivated = await superAdmin.send(
        'PATCH',
        '/admin/tenants/$clubId/activate',
      );
      expect(reactivated.status, 200);
      expect(reactivated.body['isActive'], true);
      final active = await superAdmin.call('GET', '/admin/tenants/$clubId');
      expect(jsonEncode(active), contains('"isActive":true'));
      await waitTenantProbe(suspended: false);
      debugPrint('CHECK club-reactivado: OK');

      hacSchedule2Id = (await createSchedule(
        prof2,
        clubId,
        const Duration(days: 35, minutes: 27),
      )).id;
      est1.tenantId = clubId;
      hacBooking2Id = await bookLesson(est1, hacSchedule2Id);
      debugPrint('CHECK alumno-y-profesor-operan-tras-reactivar: OK');

      await login(tester, 'est1', 'Mi Balance');
      await openTenantList(tester);
      final reactivatedTile = find.ancestor(
        of: find.text(clubName),
        matching: find.byType(GlassListRow),
      );
      expect(
        find.descendant(
          of: reactivatedTile,
          matching: find.text(suspendedLabel),
        ),
        findsNothing,
      );
      await selectTenant(tester, clubName);
      await tap(tester, find.text('Mi Balance'));
      await waitFor(tester, find.text('Reservar Nueva Clase'));
      expect(find.textContaining(suspendedMessage), findsNothing);
      await shot(tester, '10-alumno-reactivado');
      await back(tester);
      await waitFor(tester, find.text('Acciones Rápidas'));
      await logout(tester);

      await login(tester, 'prof2', 'Panel del Profesor');
      await waitFor(tester, find.text('Crear Horario'));
      expect(find.textContaining(suspendedMessage), findsNothing);
      await shot(tester, '11-profesor-reactivado');
      await logout(tester);

      debugPrint('CHECK flujo-020: OK');
    } catch (error, stack) {
      failure = '$error\n$stack';
      debugPrint('FLOW-ERROR: $failure');
    } finally {
      await cleanup();
    }

    final finalClub = await superAdmin.send('GET', '/admin/tenants/$clubId');
    debugPrint('CHECK club-final: ${finalClub.body}');
    expect(jsonEncode(finalClub.body), contains('"isActive":true'));
    debugPrint('CHECK errores-de-app: ${errors.length}');
    await tryStep('cerrar sesión final', () async {
      await logout(tester);
      return null;
    });
    expect(failure, isNull);
    expect(errors, isEmpty);
  });
}
