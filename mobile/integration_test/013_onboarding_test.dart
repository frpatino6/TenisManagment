import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/utils/club_time.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Spec 013 (alta guiada de club): valida la redirección automática al
/// asistente cuando al club le faltan pasos obligatorios, el bloqueo de
/// reservas de alumnos mientras está incompleto, el recorrido del wizard
/// (datos del club, canchas, precios y horarios), la finalización del
/// onboarding y que una reserva vuelva a funcionar después.
///
/// El club biosalud de admin1 se deja temporalmente incompleto (logo, precios
/// y horarios vacíos) porque la API no tiene endpoint de reset; al terminar se
/// restaura su configuración original y se eliminan los datos creados.
///
/// Cómo correrlo (backend local en 3012 con Atlas y emulador Android):
///   cd mobile && flutter test integration_test/013_onboarding_test.dart \
///     --flavor prod -d emulator-5554 \
///     --dart-define=API_BASE_URL=http://10.0.2.2:3012/api \
///     --dart-define=TEST_USER_PASSWORD='Test123!'
void main() {
  initE2eBinding();

  const price = 50000;
  const courtPrefix = 'ZZ-TEST-013';
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final courtName = '$courtPrefix-$stamp';

  Future<({int status, dynamic body})> api(
    ApiSession session,
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    final response = await session.send(method, path, body);
    debugPrint(
      'API $method $path -> ${response.status} ${jsonEncode(response.body)}',
    );
    return response;
  }

  List<Map<String, dynamic>> asItems(dynamic response) {
    final raw = response is List
        ? response
        : response is Map
        ? (response['items'] ??
                  response['courts'] ??
                  response['data'] ??
                  const [])
              as List
        : const [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  testWidgets('spec 013: alta guiada de club', (tester) async {
    final errors = captureAppErrors();
    Object? failure;
    await startApp(tester);

    final admin = await ApiSession.signIn('admin1');
    final tenant = await admin.call('GET', '/tenant/me') as Map;
    final tenantId = tenant['id'] as String;
    admin.tenantId = tenantId;
    final originalConfig = Map<String, dynamic>.from(
      (tenant['config'] as Map?) ?? const {},
    );
    final originalLogo = originalConfig['logo'];
    final originalPricing = originalConfig['basePricing'];
    final originalHours = originalConfig['operatingHours'];

    final prof1 = await ApiSession.signIn('prof1', tenantId: tenantId);
    final est1 = await ApiSession.signIn('est1', tenantId: tenantId);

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

    final estOriginalTenant = await activeTenant(est1, 'student');
    final profOriginalTenant = await activeTenant(prof1, 'professor');
    if (estOriginalTenant != tenantId) {
      await est1.call('POST', '/student-dashboard/active-tenant', {
        'tenantId': tenantId,
      });
    }
    if (profOriginalTenant != tenantId) {
      await prof1.call('POST', '/professor-dashboard/active-tenant', {
        'tenantId': tenantId,
      });
    }

    final studentMe = await est1.call('GET', '/student-dashboard/me') as Map;
    final studentId = studentMe['id'] as String;
    final studentDetails =
        await admin.call('GET', '/tenant/students/$studentId') as Map;
    final originalBalance = studentDetails['balance'] as num;

    // Usar una fecha más única para evitar conflictos con corridas anteriores
    final uniqueOffset = DateTime.now().millisecondsSinceEpoch % 1000;
    var slot = DateTime.utc(
      clubNow().year,
      clubNow().month,
      clubNow().day,
      clubNow().hour,
      clubNow().minute,
    ).add(Duration(days: 41 + uniqueOffset, minutes: 17));
    
    // Intentar crear el horario, si hay conflicto usar otro slot
    Map<String, dynamic> schedule;
    String scheduleId;
    try {
      schedule = await prof1.call('POST', '/professor-dashboard/schedules', {
        'date': slot.toIso8601String(),
        'startTime': slot.toIso8601String(),
        'endTime': slot.add(const Duration(hours: 1)).toIso8601String(),
        'tenantId': tenantId,
      });
      scheduleId = schedule['id'] as String;
    } catch (e) {
      // Si hay conflicto, intentar con otro horario
      debugPrint('DEBUG: Conflicto de horario, intentando con otro slot...');
      slot = slot.add(const Duration(days: 5, hours: 2));
      schedule = await prof1.call('POST', '/professor-dashboard/schedules', {
        'date': slot.toIso8601String(),
        'startTime': slot.toIso8601String(),
        'endTime': slot.add(const Duration(hours: 1)).toIso8601String(),
        'tenantId': tenantId,
      });
      scheduleId = schedule['id'] as String;
    }

    final existingCourts = asItems(await admin.call('GET', '/tenant/courts'));
    final courtId = existingCourts.isNotEmpty
        ? existingCourts.first['id'] as String
        : null;

    String? bookingId;
    String? newCourtId;
    var cleaned = false;

    Future<void> tryStep(
      String label,
      Future<Object?> Function() action,
    ) async {
      try {
        final result = await action();
        debugPrint('CLEAN: $label -> $result');
      } catch (error) {
        debugPrint('CLEAN-ERROR: $label: $error');
      }
    }

    Future<void> cleanup() async {
      if (cleaned) return;
      cleaned = true;
      await tryStep('cancelar reserva', () async {
        if (bookingId == null) return null;
        return admin.send('PATCH', '/tenant/bookings/$bookingId/cancel', {});
      });
      await tryStep('borrar cancha de prueba', () async {
        if (newCourtId == null) return null;
        return admin.send('DELETE', '/tenant/courts/$newCourtId');
      });
      await tryStep('restaurar saldo', () {
        return admin.send('PATCH', '/tenant/students/$studentId/balance', {
          'amount': originalBalance,
          'type': 'set',
          'reason': 'limpieza test e2e 013',
        });
      });
      await tryStep('borrar horario de prueba', () {
        return prof1.send(
          'DELETE',
          '/professor-dashboard/schedules/$scheduleId',
        );
      });
      await tryStep('restaurar configuracion del club', () {
        return admin.send('PUT', '/tenant/me', {
          'config': {
            'logo': originalLogo ?? '',
            'basePricing': originalPricing ?? <String, dynamic>{},
            'operatingHours':
                originalHours ?? {'schedule': <Map<String, dynamic>>[]},
          },
        });
      });
      if (estOriginalTenant != null && estOriginalTenant != tenantId) {
        await tryStep('restaurar centro activo alumno', () {
          return est1.send('POST', '/student-dashboard/active-tenant', {
            'tenantId': estOriginalTenant,
          });
        });
      }
      if (profOriginalTenant != null && profOriginalTenant != tenantId) {
        await tryStep('restaurar centro activo profesor', () {
          return prof1.send('POST', '/professor-dashboard/active-tenant', {
            'tenantId': profOriginalTenant,
          });
        });
      }
      await tryStep('estado final del onboarding', () async {
        final status = await admin.call('GET', '/tenant/onboarding');
        debugPrint('CLEAN: onboarding final=${jsonEncode(status)}');
        return status;
      });
    }

    addTearDown(cleanup);

    Future<void> backToOnboarding(WidgetTester tester, String nextStep) async {
      await tap(tester, find.byIcon(Icons.arrow_back).first);
      await waitFor(
        tester,
        find.byKey(ValueKey('onboarding-step-$nextStep-button')),
      );
      await wait(tester, 2);
    }

    Future<Map<String, dynamic>> onboardingStatus() async {
      return Map<String, dynamic>.from(
        await admin.call('GET', '/tenant/onboarding') as Map,
      );
    }

    try {
      expect(
        courtId,
        isNotNull,
        reason:
            'biosalud debe tener al menos una cancha para probar el bloqueo',
      );

      await admin.call('PATCH', '/tenant/students/$studentId/balance', {
        'amount': price * 2,
        'type': 'set',
        'reason': 'preparacion test e2e 013',
      });

      final reset = await api(admin, 'PUT', '/tenant/me', {
        'config': {
          'logo': '',
          'basePricing': <String, dynamic>{},
          'operatingHours': {'schedule': <Map<String, dynamic>>[]},
        },
      });
      expect(reset.status, 200, reason: 'reset de configuracion del club');

      final incomplete = await onboardingStatus();
      final incompleteSteps = incomplete['steps'] as Map;
      expect(incomplete['isComplete'], false);
      expect(incompleteSteps['profile'], false);
      expect(incompleteSteps['hours'], false);
      expect(incompleteSteps['pricing'], false);
      debugPrint('CHECK club-incompleto: ${jsonEncode(incomplete)}');

      final blockedLesson = await est1.send(
        'POST',
        '/student-dashboard/book-lesson',
        {
          'scheduleId': scheduleId,
          'serviceType': 'individual_class',
          'price': price,
        },
      );
      debugPrint(
        'CHECK alumno-bloqueado-clase: ${blockedLesson.status} '
        '${jsonEncode(blockedLesson.body)}',
      );
      expect(blockedLesson.status, isNot(201));
      expect(blockedLesson.status, greaterThanOrEqualTo(400));

      final blockedCourt = await est1
          .send('POST', '/student-dashboard/book-court', {
            'courtId': courtId,
            'startTime': slot.add(const Duration(hours: 2)).toIso8601String(),
            'endTime': slot.add(const Duration(hours: 3)).toIso8601String(),
            'price': price,
          });
      debugPrint(
        'CHECK alumno-bloqueado-cancha: ${blockedCourt.status} '
        '${jsonEncode(blockedCourt.body)}',
      );
      expect(blockedCourt.status, isNot(201));
      expect(blockedCourt.status, greaterThanOrEqualTo(400));
      debugPrint('CHECK bloqueo-reservas-sin-onboarding: OK');

      debugPrint('DEBUG: iniciando login como admin1');
      await login(tester, 'admin1', 'Configura tu club');
      debugPrint('DEBUG: login completado, esperando onboarding');
      await waitFor(tester, find.text('Datos del club y logo'));
      await waitFor(tester, find.text('Configuración incompleta'));
      expect(
        find.byKey(const ValueKey('onboarding-step-profile')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('onboarding-step-hours')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('onboarding-step-courts')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('onboarding-step-pricing')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('onboarding-step-professors')),
        findsOneWidget,
      );
      await shot(tester, '013-01-onboarding-incompleto');
      debugPrint('CHECK redireccion-onboarding: OK');

      await tap(
        tester,
        find.byKey(const ValueKey('onboarding-step-profile-button')),
      );
      await waitFor(tester, find.text('Configuración del Centro'));
      await wait(tester, 3);
      await tap(tester, find.text('Branding'));
      await wait(tester, 1);
      final logoField = find.widgetWithText(TextFormField, 'URL del Logo');
      await waitFor(tester, logoField);
      await tester.ensureVisible(logoField.first);
      await tester.enterText(
        logoField.first,
        'https://example.com/logo-e2e-013.png',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await wait(tester, 1);
      await tap(tester, find.widgetWithText(TextButton, 'Guardar'));
      await waitFor(tester, find.text('Configuración guardada exitosamente'));
      await backToOnboarding(tester, 'hours');
      var status = await onboardingStatus();
      expect((status['steps'] as Map)['profile'], true);
      debugPrint('CHECK paso-profile: ${jsonEncode(status)}');

      await tap(
        tester,
        find.byKey(const ValueKey('onboarding-step-courts-button')),
      );
      await waitFor(tester, find.text('Gestión de Canchas'));
      await tap(tester, find.text('Nueva Cancha'));
      await waitFor(tester, find.text('Nombre de la Cancha'));
      await wait(tester, 1);
      final nameField = find.widgetWithText(
        TextFormField,
        'Nombre de la Cancha',
      );
      final courtPriceField = find.widgetWithText(
        TextFormField,
        'Precio por hora',
      );
      await tester.ensureVisible(nameField.first);
      await tester.enterText(nameField.first, courtName);
      await tester.ensureVisible(courtPriceField.first);
      await tester.enterText(courtPriceField.first, '$price');
      FocusManager.instance.primaryFocus?.unfocus();
      await wait(tester, 1);
      await tap(tester, find.text('Crear Cancha'));
      await waitFor(tester, find.text('Gestión de Canchas'));
      await wait(tester, 3); // Esperar más tiempo para que la lista se actualice
      
      // Verificar que la cancha se creó correctamente vía API
      final courts = asItems(await admin.call('GET', '/tenant/courts'));
      debugPrint('DEBUG: canchas encontradas: ${courts.map((c) => c['name']).toList()}');
      final createdCourt = courts.firstWhere(
        (court) => court['name'] == courtName,
        orElse: () => <String, dynamic>{},
      );
      expect(createdCourt.isNotEmpty, true, reason: 'La cancha debe existir en la BD');
      newCourtId = createdCourt['id'] as String;
      
      // Tomar captura y volver al onboarding (no necesitamos ver la cancha en la lista)
      await shot(tester, '013-02-cancha-creada');
      await backToOnboarding(tester, 'pricing');
      status = await onboardingStatus();
      expect((status['steps'] as Map)['courts'], true);
      debugPrint('CHECK paso-canchas: ${jsonEncode(status)}');

      await tap(
        tester,
        find.byKey(const ValueKey('onboarding-step-pricing-button')),
      );
      await waitFor(tester, find.text('Configuración del Centro'));
      await wait(tester, 3);
      for (final field in const [
        ('Clase Individual', '50000'),
        ('Clase Grupal', '35000'),
        ('Alquiler de Cancha', '25000'),
      ]) {
        final input = find.widgetWithText(TextFormField, field.$1);
        await waitFor(tester, input);
        await tester.ensureVisible(input.first);
        await tester.enterText(input.first, field.$2);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await wait(tester, 1);
      await tap(tester, find.widgetWithText(TextButton, 'Guardar'));
      await waitFor(tester, find.text('Configuración guardada exitosamente'));
      await backToOnboarding(tester, 'hours');
      status = await onboardingStatus();
      expect((status['steps'] as Map)['pricing'], true);
      debugPrint('CHECK paso-precios: ${jsonEncode(status)}');

      await tap(
        tester,
        find.byKey(const ValueKey('onboarding-step-hours-button')),
      );
      await waitFor(tester, find.text('Configuración del Centro'));
      await wait(tester, 3);
      await waitFor(tester, find.text('Guardar Horarios'));
      await tap(tester, find.text('Guardar Horarios'));
      await waitFor(
        tester,
        find.text('Horarios de operación guardados exitosamente'),
      );
      await tap(tester, find.byIcon(Icons.arrow_back).first);
      await waitFor(tester, find.text('¡Tu club está listo!'));
      await shot(tester, '013-03-onboarding-completo');
      status = await onboardingStatus();
      final completedSteps = status['steps'] as Map;
      expect(status['isComplete'], true);
      expect(completedSteps['profile'], true);
      expect(completedSteps['hours'], true);
      expect(completedSteps['courts'], true);
      expect(completedSteps['pricing'], true);
      debugPrint('CHECK profesores-opcional: ${completedSteps['professors']}');
      debugPrint('CHECK onboarding-completo: ${jsonEncode(status)}');

      await tap(tester, find.text('Ir al dashboard'));
      await waitFor(tester, find.text('Accesos Rápidos'));
      expect(find.text('Configuración incompleta'), findsNothing);
      debugPrint('CHECK dashboard-tras-onboarding: OK');

      final booked = await est1.send('POST', '/student-dashboard/book-lesson', {
        'scheduleId': scheduleId,
        'serviceType': 'individual_class',
        'price': price,
      });
      debugPrint(
        'CHECK reserva-post-onboarding: ${booked.status} ${jsonEncode(booked.body)}',
      );
      expect(
        booked.status,
        201,
        reason:
            'reserva debe funcionar con onboarding completo: ${booked.body}',
      );
      bookingId = (booked.body as Map)['id'] as String;
      debugPrint('CHECK flujo-013: OK');
    } catch (error, stack) {
      failure = '$error\n$stack';
      debugPrint('FLOW-ERROR: $failure');
    } finally {
      await cleanup();
    }

    debugPrint('CHECK errores-de-app: ${errors.length}');
    await tryStep('cerrar sesión final', () async {
      await logout(tester);
      return null;
    });
    expect(failure, isNull);
    expect(errors, isEmpty);
  });
}
