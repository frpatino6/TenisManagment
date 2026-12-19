import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/utils/club_time.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/court_blocks_sheet.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Spec 007 (gestión de canchas): verifica el comportamiento corregido con
/// `expect` e imprime `VEREDICTO` por comprobación. Con
/// `--dart-define=API_BASE_URL=http://localhost:3000/api` la app y la API
/// apuntan al backend local.
/// Solo toca canchas propias (prefijo `ZZ-TEST-007`) y limpia al terminar.
const _prefix = 'ZZ-TEST-007';
const _price = 50000;

typedef ApiResponse = ({int status, dynamic body});

Future<ApiResponse> api(
  ApiSession session,
  String method,
  String path, [
  Map<String, Object?>? body,
  bool retry = true,
]) async {
  for (var attempt = 0; attempt < (retry ? 4 : 1); attempt++) {
    try {
      final response = await session.send(method, path, body);
      if (response.status != 429) return response;
    } on FormatException {
      if (!retry) return (status: 0, body: null);
    }
    await Future<void>.delayed(const Duration(seconds: 3));
  }
  return (status: 0, body: null);
}

Future<bool> appears(
  WidgetTester tester,
  Finder finder, [
  int seconds = 20,
]) async {
  for (var i = 0; i < seconds * 5 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  return finder.evaluate().isNotEmpty;
}

Future<void> mustSee(WidgetTester tester, Finder finder) async {
  if (!await appears(tester, finder)) throw StateError('no apareció: $finder');
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await mustSee(tester, finder);
  await tester.ensureVisible(finder.first);
  await wait(tester, 1);
  await tester.tap(finder.first);
  await wait(tester, 1);
}

void main() {
  initE2eBinding();

  final verdicts = <String>[];
  final courtIds = <String>{};
  final bookingIds = <String>{};

  void verdict(String check, String text) {
    final line = 'VEREDICTO $check: $text';
    verdicts.add(line);
    debugPrint(line);
  }

  DateTime slot(int days, int hour) {
    final target = clubNow().add(Duration(days: 2 + days % 24));
    return DateTime.utc(target.year, target.month, target.day, hour);
  }

  Future<ApiResponse> bookCourt(
    ApiSession session,
    String courtId,
    DateTime start,
    DateTime end, {
    String? studentId,
    num price = _price,
  }) async {
    final response =
        await api(session, 'POST', '/student-dashboard/book-court', {
          'courtId': courtId,
          'startTime': start.toIso8601String(),
          'endTime': end.toIso8601String(),
          'price': price,
          'studentId': ?studentId,
        }, false);
    final body = response.body;
    if (response.status == 201 && body is Map && body['id'] != null) {
      bookingIds.add(body['id'] as String);
    }
    return response;
  }

  Future<ApiResponse> bookLesson(
    ApiSession session,
    String scheduleId,
    num price,
  ) async {
    final response = await api(
      session,
      'POST',
      '/student-dashboard/book-lesson',
      {
        'scheduleId': scheduleId,
        'serviceType': 'individual_class',
        'price': price,
      },
      false,
    );
    final body = response.body;
    if (response.status == 201 && body is Map && body['id'] != null) {
      bookingIds.add(body['id'] as String);
    }
    return response;
  }

  Future<num> balanceOf(ApiSession admin, String studentId) async =>
      (await admin.call('GET', '/tenant/students/$studentId'))['balance']
          as num;

  Future<num> storedPrice(ApiSession admin, String bookingId) async {
    final response = await admin.call('GET', '/tenant/bookings/$bookingId');
    final data = response['data'] ?? response;
    return data['price'] as num;
  }

  Future<({ApiSession session, String id, String how})> secondStudent(
    ApiSession admin,
    String est1Id,
    List<Future<void> Function()> restores,
  ) async {
    final tenantId = admin.tenantId!;
    Future<String?> activeTenant(ApiSession session) async {
      final response = await session.send(
        'GET',
        '/student-dashboard/active-tenant',
      );
      final body = response.body;
      return response.status == 200 && body is Map
          ? body['tenantId'] as String?
          : null;
    }

    Future<void> activate(ApiSession session) async {
      final previous = await activeTenant(session);
      await session.call('POST', '/student-dashboard/active-tenant', {
        'tenantId': tenantId,
      });
      if (previous != null && previous != tenantId) {
        restores.add(
          () => session.call('POST', '/student-dashboard/active-tenant', {
            'tenantId': previous,
          }),
        );
      }
    }

    final listed = await admin.call('GET', '/tenant/students?limit=100');
    final students = ((listed['students'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    for (final student in students) {
      final email = student['email'] as String? ?? '';
      if (student['id'] == est1Id || !email.endsWith('@tennis.test')) continue;
      try {
        final session = await ApiSession.signIn(
          email.substring(0, email.indexOf('@')),
          tenantId: tenantId,
        );
        final me = await session.call('GET', '/student-dashboard/me');
        if (me['id'] != student['id']) continue;
        await activate(session);
        return (
          session: session,
          id: student['id'] as String,
          how: 'alumno existente del club (${student['email']})',
        );
      } catch (error) {
        debugPrint('alumno ${student['email']} no utilizable: $error');
      }
    }
    final session = await ApiSession.signIn('est2');
    final me = await session.call('GET', '/student-dashboard/me');
    await session.call('POST', '/student-dashboard/tenants/$tenantId/join');
    session.tenantId = tenantId;
    await activate(session);
    return (
      session: session,
      id: me['id'] as String,
      how:
          'est2 unido a biosalud desde el directorio (no se puede sacar del '
          'club: solo se restaura su club activo y su saldo)',
    );
  }

  Future<String> createCourt(
    ApiSession admin,
    String label, {
    num price = _price,
  }) async {
    final name = '$_prefix-$label-${DateTime.now().millisecondsSinceEpoch}';
    final court = await admin.call('POST', '/tenant/courts', {
      'name': name,
      'type': 'tennis',
      'price': price,
      'description': 'cancha de prueba spec 007',
    });
    final id = court['id'] as String;
    courtIds.add(id);
    return id;
  }

  Future<List<Map<String, dynamic>>> listCourts(ApiSession admin) async {
    final response = await admin.call('GET', '/tenant/courts');
    final raw = response is List
        ? response
        : (response['items'] ??
                  response['courts'] ??
                  response['data'] ??
                  const [])
              as List;
    return raw.cast<Map<String, dynamic>>();
  }

  String courtName(List<Map<String, dynamic>> courts, String id) =>
      courts.firstWhere((c) => c['id'] == id)['name'] as String;

  Future<void> goBack(WidgetTester tester) async {
    if (find.byType(BackButton).evaluate().isNotEmpty) {
      await press(tester, find.byType(BackButton));
    } else if (find.byIcon(Icons.arrow_back).evaluate().isNotEmpty) {
      await press(tester, find.byIcon(Icons.arrow_back));
    } else {
      await tester.pageBack();
      await wait(tester, 2);
    }
  }

  Future<void> searchCourt(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(TextField).first, name);
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 3);
  }

  Future<void> openCourtMenu(WidgetTester tester, String name) async {
    await press(tester, find.byTooltip('Actualizar lista'));
    await wait(tester, 3);
    await press(tester, find.text('Todos'));
    await searchCourt(tester, name);
    await mustSee(tester, find.text(name));
    for (var i = 0; i < 75; i++) {
      if (find.byIcon(Icons.more_vert).evaluate().length == 1) break;
      await tester.pump(const Duration(milliseconds: 200));
    }
    await press(tester, find.byIcon(Icons.more_vert));
  }

  Future<void> acceptPicker(WidgetTester tester) async {
    final accept = find.byWidgetPredicate(
      (w) =>
          w is TextButton &&
          w.child is Text &&
          const ['ACEPTAR', 'Aceptar', 'OK'].contains((w.child as Text).data),
    );
    await press(tester, accept);
  }

  Future<void> pickDateTime(
    WidgetTester tester,
    String label,
    DateTime day,
    DateTime shownMonth,
  ) async {
    final sheet = find.byType(CourtBlocksSheet);
    await press(
      tester,
      find.descendant(of: sheet, matching: find.textContaining('$label:')),
    );
    await mustSee(tester, find.byType(DatePickerDialog));
    if (day.month != shownMonth.month) {
      await press(tester, find.byTooltip('Mes siguiente'));
    }
    await press(
      tester,
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('${day.day}'),
      ),
    );
    await acceptPicker(tester);
    await mustSee(tester, find.byType(TimePickerDialog));
    await acceptPicker(tester);
    await wait(tester, 1);
  }

  testWidgets('spec 007: limpieza + UI de canchas (borrar, bloqueos, calendario)', (
    tester,
  ) async {
    await startApp(tester);
    final fixture = await E2eFixture.create();
    addTearDown(fixture.cleanUp);
    final admin = fixture.admin;
    final est1 = fixture.student;
    final est1Id =
        (await est1.call('GET', '/student-dashboard/me'))['id'] as String;
    fixture.studentId = est1Id;

    Future<void> sweep() async {
      for (final court in await listCourts(admin)) {
        final name = court['name'] as String? ?? '';
        if (!name.startsWith(_prefix)) continue;
        final found = await api(
          admin,
          'GET',
          '/tenant/bookings?courtId=${court['id']}&limit=100',
        );
        final items = found.body is Map
            ? ((found.body as Map)['bookings'] as List? ?? const [])
            : const [];
        for (final item in items.cast<Map<String, dynamic>>()) {
          final c = await api(
            admin,
            'PATCH',
            '/tenant/bookings/${item['id']}/cancel',
            {},
          );
          debugPrint('CLEAN: cancelar reserva ${item['id']} -> ${c.status}');
        }
        final blocks = await api(
          admin,
          'GET',
          '/tenant/courts/${court['id']}/blocks',
        );
        final blocksBody = blocks.body;
        if (blocksBody is Map && blocksBody['data'] is List) {
          for (final b in (blocksBody['data'] as List).cast<Map>()) {
            await api(
              admin,
              'DELETE',
              '/tenant/courts/${court['id']}/blocks/${b['id']}',
            );
          }
        }
        final r = await api(admin, 'DELETE', '/tenant/courts/${court['id']}');
        debugPrint('CLEAN: borrar cancha $name -> ${r.status}');
      }
    }

    final failures = <String>[];
    Future<void> uiStep(
      String name,
      Future<void> Function() body, [
      int seconds = 90,
    ]) async {
      try {
        await body().timeout(Duration(seconds: seconds));
      } catch (error) {
        failures.add(name);
        debugPrint('UI PASO FALLÓ [$name]: $error');
        debugPrint('UI pantalla: ${screenTexts(tester)}');
      }
    }

    await sweep();
    await admin.call('PATCH', '/tenant/students/$est1Id/balance', {
      'amount': 1000000,
      'type': 'set',
      'reason': 'prueba spec 007',
    });
    try {
      final courtA = await createCourt(admin, 'ui-con-reservas');
      final booked = await bookCourt(est1, courtA, slot(52, 10), slot(52, 11));
      debugPrint('DATA: reserva futura -> ${booked.status}');
      final courtB = await createCourt(admin, 'ui-bloqueos');
      final nameA = courtName(await listCourts(admin), courtA);
      final nameB = courtName(await listCourts(admin), courtB);
      final blockReason = '$_prefix bloqueo-ui';

      await uiStep('abrir gestión de canchas', () async {
        await login(tester, 'admin1', 'Accesos Rápidos');
        await press(tester, find.text('Gestionar canchas'));
        await mustSee(tester, find.text('Gestión de Canchas'));
      });

      await uiStep('7a borrar cancha con reserva futura', () async {
        await openCourtMenu(tester, nameA);
        await press(tester, find.text('Eliminar'));
        await press(tester, find.widgetWithText(ElevatedButton, 'Eliminar'));
        await mustSee(tester, find.text('No se puede eliminar'));
        await mustSee(
          tester,
          find.text(
            'La cancha tiene reservas futuras; desactívala en su lugar',
          ),
        );
        await shot(tester, '01-ui-borrar-con-reservas');
        await press(tester, find.widgetWithText(ElevatedButton, 'Desactivar'));
        await wait(tester, 3);
        final court = (await listCourts(
          admin,
        )).firstWhere((c) => c['id'] == courtA);
        expect(
          court['isActive'],
          isFalse,
          reason: 'la cancha debe quedar inactiva',
        );
        verdict(
          '7a UI borrar-cancha-con-reservas',
          'OK: diálogo con mensaje y botón Desactivar; la cancha quedó inactiva',
        );
      });

      await uiStep('7b crear bloqueo desde la app', () async {
        await goBack(tester);
        await mustSee(tester, find.text('Accesos Rápidos'));
        await press(tester, find.text('Gestionar canchas'));
        await mustSee(tester, find.text('Gestión de Canchas'));
        await openCourtMenu(tester, nameB);
        await press(tester, find.text('Bloqueos'));
        await mustSee(tester, find.byType(CourtBlocksSheet));
        final now = DateTime.now();
        final tomorrow = now.add(const Duration(days: 1));
        final afterTomorrow = now.add(const Duration(days: 2));
        await pickDateTime(tester, 'Inicio', tomorrow, now);
        await pickDateTime(tester, 'Fin', afterTomorrow, tomorrow);
        await tester.enterText(
          find.descendant(
            of: find.byType(CourtBlocksSheet),
            matching: find.widgetWithText(TextField, 'Motivo'),
          ),
          blockReason,
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await wait(tester, 1);
        await press(tester, find.text('Crear bloqueo'));
        await mustSee(tester, find.text('Bloqueo creado exitosamente'));
        await mustSee(tester, find.text(blockReason));
        await shot(tester, '02-ui-bloqueo-creado');
        final blocks = await admin.call('GET', '/tenant/courts/$courtB/blocks');
        expect((blocks['data'] as List).length, 1);
        verdict(
          '7b UI crear-bloqueo',
          'OK: el bloqueo aparece en la lista de la app y existe en el backend',
        );
        Navigator.of(tester.element(find.byType(CourtBlocksSheet))).pop();
        await wait(tester, 2);
      });

      await uiStep('7c calendario de canchas', () async {
        if (find.byType(CourtBlocksSheet).evaluate().isNotEmpty) {
          Navigator.of(tester.element(find.byType(CourtBlocksSheet))).pop();
          await wait(tester, 2);
        }
        await press(tester, find.byTooltip('Calendario de canchas'));
        await mustSee(tester, find.text('Calendario de canchas'));
        await press(tester, find.byTooltip('Día siguiente'));
        await mustSee(tester, find.text(nameB));
        await mustSee(tester, find.text('Bloqueo'));
        await mustSee(tester, find.text(blockReason));
        await shot(tester, '03-ui-calendario');
        verdict(
          '7c UI calendario-de-canchas',
          'OK: se ve la cancha y su bloqueo del día siguiente',
        );
        await goBack(tester);
      });
    } finally {
      await sweep();
      await admin.call('PATCH', '/tenant/students/$est1Id/balance', {
        'amount': 0,
        'type': 'set',
        'reason': 'limpieza test e2e',
      });
      debugPrint('CLEAN: fin');
    }
    expect(failures, isEmpty, reason: 'pasos de UI fallidos: $failures');
  });

  testWidgets('spec 007: comprobaciones por API (sin pantalla)', (
    tester,
  ) async {
    await startApp(tester);
    final fixture = await E2eFixture.create();
    addTearDown(fixture.cleanUp);
    final admin = fixture.admin;
    final est1 = fixture.student;
    final est1Id =
        (await est1.call('GET', '/student-dashboard/me'))['id'] as String;
    fixture.studentId = est1Id;

    final restores = <Future<void> Function()>[];
    final extraSchedules = <String>[];
    final second = await secondStudent(admin, est1Id, restores);
    final est2 = second.session;
    final est2Id = second.id;
    final est2Label = second.how;
    debugPrint('DATA: segundo estudiante -> $est2Label');
    for (final student in {est1Id, est2Id}) {
      await admin.call('PATCH', '/tenant/students/$student/balance', {
        'amount': 1000000,
        'type': 'set',
        'reason': 'prueba spec 007',
      });
    }

    int created(List<ApiResponse> results) =>
        results.where((r) => r.status == 201).length;

    try {
      final withBooking = await createCourt(admin, 'api-con-reservas');
      final booked = await bookCourt(
        est1,
        withBooking,
        slot(55, 10),
        slot(55, 11),
      );
      expect(booked.status, 201, reason: 'reserva futura de preparación');
      final delete = await api(admin, 'DELETE', '/tenant/courts/$withBooking');
      final stillThere = (await listCourts(
        admin,
      )).any((c) => c['id'] == withBooking);
      verdict(
        '1 borrar-cancha-con-reservas-futuras',
        '${delete.status == 409 && stillThere ? "OK" : "FALLA"}: '
            'borrado HTTP ${delete.status}, la cancha '
            '${stillThere ? "sigue" : "ya no existe"}',
      );
      expect(delete.status, 409);
      expect(stillThere, isTrue);

      final empty = await createCourt(admin, 'api-sin-reservas');
      final deleteEmpty = await api(admin, 'DELETE', '/tenant/courts/$empty');
      verdict(
        '2 borrar-cancha-sin-reservas',
        '${deleteEmpty.status == 200 ? "OK" : "FALLA"}: '
            'HTTP ${deleteEmpty.status}',
      );
      expect(deleteEmpty.status, 200);
      courtIds.remove(empty);

      final raceCourt = await createCourt(admin, 'api-carrera');
      final exactCounts = <int>[];
      final overlapCounts = <int>[];
      for (var round = 0; round < 5; round++) {
        final exactResults = await Future.wait([
          bookCourt(
            est1,
            raceCourt,
            slot(56 + round, 10),
            slot(56 + round, 11),
          ),
          bookCourt(
            est2,
            raceCourt,
            slot(56 + round, 10),
            slot(56 + round, 11),
          ),
        ]);
        exactCounts.add(created(exactResults));
        final overlapStart = slot(62 + round, 10);
        final overlapResults = await Future.wait([
          bookCourt(est1, raceCourt, overlapStart, slot(62 + round, 11)),
          bookCourt(
            est2,
            raceCourt,
            overlapStart.add(const Duration(minutes: 30)),
            slot(62 + round, 11).add(const Duration(minutes: 30)),
          ),
        ]);
        overlapCounts.add(created(overlapResults));
        expect(
          exactResults.where((r) => r.status != 201).map((r) => r.status),
          everyElement(409),
          reason: 'misma franja, ronda $round',
        );
        expect(
          overlapResults.where((r) => r.status != 201).map((r) => r.status),
          everyElement(409),
          reason: 'franja solapada, ronda $round',
        );
      }
      verdict(
        '3 doble-reserva-misma-franja ($est2Label)',
        'creadas por ronda: $exactCounts (esperado: 1 en cada una)',
      );
      verdict(
        '4 franjas-solapadas',
        'creadas por ronda: $overlapCounts (esperado: 1 en cada una)',
      );
      expect(exactCounts, everyElement(1));
      expect(overlapCounts, everyElement(1));

      final classCounts = <int>[];
      for (var round = 0; round < 3; round++) {
        final schedule = await fixture.createSchedule(
          Duration(days: 12 + round),
        );
        Future<ApiResponse> lesson(ApiSession session) =>
            api(session, 'POST', '/student-dashboard/book-lesson', {
              'scheduleId': schedule.id,
              'serviceType': 'individual_class',
              'price': _price,
            }, false);
        final results = await Future.wait([lesson(est1), lesson(est2)]);
        for (final r in results) {
          final body = r.body;
          if (r.status == 201 && body is Map && body['id'] != null) {
            bookingIds.add(body['id'] as String);
          }
        }
        classCounts.add(created(results));
      }
      verdict(
        '5 horario-de-clase-simultaneo (7c)',
        'creadas por ronda: $classCounts (esperado: 1 en cada una)',
      );
      expect(classCounts, everyElement(1));

      final blockCourt = await createCourt(admin, 'api-bloqueo');
      final blockStart = slot(80, 10);
      final blockEnd = slot(80, 12);
      final blocksPath = '/tenant/courts/$blockCourt/blocks';
      Map<String, Object?> blockBody(DateTime s, DateTime e) => {
        'startTime': s.toIso8601String(),
        'endTime': e.toIso8601String(),
        'reason': 'prueba spec 007',
      };
      final block = await api(
        admin,
        'POST',
        blocksPath,
        blockBody(blockStart, blockEnd),
        false,
      );
      expect(block.status, 201);
      final blockId = (block.body as Map)['data']['id'] as String;
      final inBlock = await bookCourt(
        est1,
        blockCourt,
        slot(80, 10),
        slot(80, 11),
      );
      verdict(
        '6a bloqueo-de-cancha',
        'crear HTTP ${block.status}, reservar dentro HTTP ${inBlock.status}',
      );
      expect(inBlock.status, 409);

      final calendar = await admin.call(
        'GET',
        '/tenant/courts/calendar?date=${_dateOf(blockStart)}',
      );
      final entry = ((calendar['data']['courts'] as List).cast<Map>())
          .firstWhere((c) => c['id'] == blockCourt);
      verdict(
        '6c calendario-por-cancha',
        'bloqueos: ${(entry['blocks'] as List).length}',
      );
      expect((entry['blocks'] as List).length, 1);

      final bookedAt = await bookCourt(
        est1,
        blockCourt,
        slot(81, 10),
        slot(81, 11),
      );
      expect(bookedAt.status, 201);
      final blockOnBooking = await api(
        admin,
        'POST',
        blocksPath,
        blockBody(slot(81, 9), slot(81, 12)),
        false,
      );
      final conflictsData = blockOnBooking.body is Map
          ? (blockOnBooking.body as Map)['data']
          : null;
      final conflicts = conflictsData is Map
          ? conflictsData['conflicts']
          : null;
      final listed = await admin.call('GET', blocksPath);
      verdict(
        '6d bloqueo-sobre-reserva',
        'HTTP ${blockOnBooking.status}, conflicts: '
            '${conflicts is List ? conflicts.length : conflicts}, '
            'bloqueos existentes: ${(listed['data'] as List).length}',
      );
      expect(blockOnBooking.status, 409);
      expect(conflicts, isA<List>());
      expect((conflicts as List), isNotEmpty);
      expect((listed['data'] as List).length, 1);

      final calendar81 = await admin.call(
        'GET',
        '/tenant/courts/calendar?date=${_dateOf(slot(81, 10))}',
      );
      final entry81 = ((calendar81['data']['courts'] as List).cast<Map>())
          .firstWhere((c) => c['id'] == blockCourt);
      expect((entry81['reservations'] as List).length, 1);

      final del = await api(admin, 'DELETE', '$blocksPath/$blockId');
      final again = await bookCourt(
        est1,
        blockCourt,
        slot(80, 10),
        slot(80, 11),
      );
      verdict(
        '6e borrar-bloqueo-permite-reservar',
        'borrar HTTP ${del.status}, reservar HTTP ${again.status}',
      );
      expect(del.status, 200);
      expect(again.status, 201);

      final byAdmin = await bookCourt(
        admin,
        blockCourt,
        slot(82, 10),
        slot(82, 11),
        studentId: est1Id,
      );
      final byAdminBody = byAdmin.body;
      final owner = byAdminBody is Map ? byAdminBody['studentId'] : null;
      final conflict = await bookCourt(
        admin,
        blockCourt,
        slot(82, 10),
        slot(82, 11),
        studentId: est1Id,
      );
      verdict(
        '7 reserva-por-admin-a-nombre-de-estudiante',
        'HTTP ${byAdmin.status}, studentId $owner, misma franja otra vez: '
            'HTTP ${conflict.status}',
      );
      expect(byAdmin.status, 201);
      expect(owner, est1Id);
      expect(conflict.status, 409);

      final priceCourt = await createCourt(admin, 'api-precio');
      final balanceBefore = await balanceOf(admin, est1Id);
      final tampered = await bookCourt(
        est1,
        priceCourt,
        slot(90, 10),
        slot(90, 12),
        price: 0.01,
      );
      expect(tampered.status, 201, reason: 'reserva con precio manipulado');
      final tamperedBody = tampered.body as Map;
      final tamperedId = tamperedBody['id'] as String;
      const expectedCourtPrice = _price * 2;
      final storedCourtPrice = await storedPrice(admin, tamperedId);
      final courtCharge = balanceBefore - await balanceOf(admin, est1Id);
      verdict(
        '8a precio-de-cancha-manipulado',
        'respuesta ${tamperedBody['price']}, guardado $storedCourtPrice, '
            'descontado $courtCharge (esperado $expectedCourtPrice)',
      );
      expect(tamperedBody['price'], expectedCourtPrice);
      expect(storedCourtPrice, expectedCourtPrice);
      expect(courtCharge, expectedCourtPrice);

      final baselineSchedule = await fixture.createSchedule(
        const Duration(days: 17),
      );
      final baseline = await bookLesson(est1, baselineSchedule.id, _price);
      expect(baseline.status, 201, reason: 'clase de referencia');
      final effectivePrice = (baseline.body as Map)['price'] as num;
      final tamperedSchedule = await fixture.createSchedule(
        const Duration(days: 18),
      );
      final balanceLesson = await balanceOf(admin, est1Id);
      final lessonTampered = await bookLesson(est1, tamperedSchedule.id, 1);
      expect(lessonTampered.status, 201, reason: 'clase con precio manipulado');
      final lessonBody = lessonTampered.body as Map;
      final lessonCharge = balanceLesson - await balanceOf(admin, est1Id);
      verdict(
        '8b precio-de-clase-manipulado',
        'precio efectivo $effectivePrice, cobrado ${lessonBody['price']}, '
            'descontado $lessonCharge (enviado: 1)',
      );
      expect(effectivePrice, greaterThan(1));
      expect(lessonBody['price'], effectivePrice);
      expect(
        await storedPrice(admin, lessonBody['id'] as String),
        effectivePrice,
      );
      expect(lessonCharge, effectivePrice);

      final admin2 = await ApiSession.signIn('admin2');
      final tenant2 = await admin2.call('GET', '/tenant/me') as Map;
      final tenant2Id = (tenant2['id'] ?? tenant2['_id']) as String;
      final crossResults = <String, int>{};
      for (final entry in <String, String?>{
        'sin X-Tenant-ID': null,
        'X-Tenant-ID propio': tenant2Id,
        'X-Tenant-ID de biosalud': admin.tenantId,
      }.entries) {
        admin2.tenantId = entry.value;
        final attempt =
            await api(admin2, 'POST', '/student-dashboard/book-court', {
              'courtId': priceCourt,
              'startTime': slot(91, 10).toIso8601String(),
              'endTime': slot(91, 11).toIso8601String(),
              'studentId': est1Id,
            }, false);
        final attemptBody = attempt.body;
        if (attempt.status == 201 && attemptBody is Map) {
          bookingIds.add(attemptBody['id'] as String);
        }
        crossResults[entry.key] = attempt.status;
      }
      verdict(
        '9 admin-de-otro-club-reserva-en-biosalud',
        'HTTP por caso: $crossResults (esperado 403 en todos)',
      );
      expect(crossResults.values, everyElement(403));

      final freeCourt = await createCourt(admin, 'api-gratis', price: 0);
      final freeBefore = await balanceOf(admin, est1Id);
      final free = await bookCourt(
        est1,
        freeCourt,
        slot(92, 10),
        slot(92, 11),
        price: _price,
      );
      final freeBalanceAfter = await balanceOf(admin, est1Id);
      verdict(
        '10 cancha-con-precio-0-gratis',
        'HTTP ${free.status}, precio ${free.body is Map ? (free.body as Map)['price'] : null}, '
            'saldo ${freeBefore - freeBalanceAfter} descontado',
      );
      expect(free.status, 201);
      expect((free.body as Map)['price'], 0);
      expect(freeBalanceAfter, freeBefore);

      final lessonCourt = await createCourt(admin, 'api-clase-bloqueo');
      final lessonBlock = await api(
        admin,
        'POST',
        '/tenant/courts/$lessonCourt/blocks',
        blockBody(slot(83, 10), slot(83, 12)),
        false,
      );
      expect(lessonBlock.status, 201);
      final classStart = slot(83, 10);
      final scheduleAttempt = await api(
        fixture.professor,
        'POST',
        '/professor-dashboard/schedules',
        {
          'date': classStart.toIso8601String(),
          'startTime': classStart.toIso8601String(),
          'endTime': classStart.add(const Duration(hours: 1)).toIso8601String(),
          'tenantId': admin.tenantId,
          'courtId': lessonCourt,
        },
        false,
      );
      var lessonStatus = 0;
      final scheduleBody = scheduleAttempt.body;
      if (scheduleAttempt.status == 201 && scheduleBody is Map) {
        final scheduleId = scheduleBody['id'] as String;
        extraSchedules.add(scheduleId);
        lessonStatus = (await bookLesson(est1, scheduleId, _price)).status;
      }
      verdict(
        '11 clase-con-cancha-sobre-bloqueo',
        'crear horario HTTP ${scheduleAttempt.status}, reservar clase HTTP '
            '$lessonStatus (esperado 409 en uno de los dos pasos)',
      );
      expect(
        scheduleAttempt.status == 409 || lessonStatus == 409,
        isTrue,
        reason: 'la clase con cancha bloqueada debe rechazarse',
      );
    } finally {
      for (final id in bookingIds) {
        final r = await api(admin, 'PATCH', '/tenant/bookings/$id/cancel', {});
        debugPrint('CLEAN: cancelar reserva $id -> ${r.status}');
      }
      for (final id in courtIds) {
        final blocks = await api(admin, 'GET', '/tenant/courts/$id/blocks');
        final body = blocks.body;
        if (body is Map && body['data'] is List) {
          for (final b in (body['data'] as List).cast<Map>()) {
            await api(admin, 'DELETE', '/tenant/courts/$id/blocks/${b['id']}');
          }
        }
        final r = await api(admin, 'DELETE', '/tenant/courts/$id');
        debugPrint('CLEAN: borrar cancha $id -> ${r.status}');
      }
      for (final id in extraSchedules) {
        await api(
          fixture.professor,
          'DELETE',
          '/professor-dashboard/schedules/$id',
        );
      }
      for (final restore in restores) {
        try {
          await restore();
        } catch (error) {
          debugPrint('CLEAN-ERROR: restaurar club activo: $error');
        }
      }
      for (final student in {est1Id, est2Id}) {
        await admin.call('PATCH', '/tenant/students/$student/balance', {
          'amount': 0,
          'type': 'set',
          'reason': 'limpieza test e2e',
        });
      }
      debugPrint('CLEAN: fin API');
    }
  });
}

String _dateOf(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
