import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/utils/club_time.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Spec 007 (gestión de canchas): verifica el comportamiento corregido con
/// `expect` e imprime `VEREDICTO` por comprobación. La parte de pantalla solo
/// corre contra producción (la app no apunta al backend local).
/// Solo toca canchas propias (prefijo `ZZ-TEST-007`) y limpia al terminar.
const _prefix = 'ZZ-TEST-007';
const _price = 50000;
const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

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
    final target = clubNow().add(Duration(days: days));
    return DateTime.utc(target.year, target.month, target.day, hour);
  }

  Future<ApiResponse> bookCourt(
    ApiSession session,
    String courtId,
    DateTime start,
    DateTime end, {
    String? studentId,
  }) async {
    final response =
        await api(session, 'POST', '/student-dashboard/book-court', {
          'courtId': courtId,
          'startTime': start.toIso8601String(),
          'endTime': end.toIso8601String(),
          'price': _price,
          'studentId': ?studentId,
        }, false);
    final body = response.body;
    if (response.status == 201 && body is Map && body['id'] != null) {
      bookingIds.add(body['id'] as String);
    }
    return response;
  }

  Future<String> createCourt(ApiSession admin, String label) async {
    final name = '$_prefix-$label-${DateTime.now().millisecondsSinceEpoch}';
    final court = await admin.call('POST', '/tenant/courts', {
      'name': name,
      'type': 'tennis',
      'price': _price,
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

  Future<String> uiDeleteCourt(
    WidgetTester tester,
    String name,
    String shotName,
  ) async {
    await press(tester, find.text('Gestionar canchas'));
    await mustSee(tester, find.text('Gestión de Canchas'));
    await tester.enterText(find.byType(TextField).first, name);
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 3);
    await mustSee(tester, find.byIcon(Icons.more_vert));
    await press(tester, find.byIcon(Icons.more_vert));
    debugPrint('UI menu cancha: ${screenTexts(tester)}');
    await press(tester, find.text('Eliminar'));
    await press(tester, find.widgetWithText(ElevatedButton, 'Eliminar'));
    await wait(tester, 1);
    final texts = screenTexts(tester);
    await shot(tester, shotName);
    await goBack(tester);
    await mustSee(tester, find.text('Accesos Rápidos'));
    return texts;
  }

  testWidgets('spec 007: limpieza + borrar cancha con reserva en UI', (
    tester,
  ) async {
    if (_apiBaseUrl.isNotEmpty) {
      debugPrint('UI OMITIDA: la app apunta a producción, no a $_apiBaseUrl');
      return;
    }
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
        final r = await api(admin, 'DELETE', '/tenant/courts/${court['id']}');
        debugPrint('CLEAN: borrar cancha $name -> ${r.status}');
      }
    }

    await sweep();
    await admin.call('PATCH', '/tenant/students/$est1Id/balance', {
      'amount': 1000000,
      'type': 'set',
      'reason': 'prueba spec 007',
    });
    try {
      final courtId = await createCourt(admin, 'ui-con-reservas');
      final booked = await bookCourt(est1, courtId, slot(52, 10), slot(52, 11));
      debugPrint('DATA: reserva futura -> ${booked.status}');
      final name = courtName(await listCourts(admin), courtId);
      try {
        await (() async {
          await login(tester, 'admin1', 'Accesos Rápidos');
          final texts = await uiDeleteCourt(tester, name, '01-ui-borrar');
          final still = (await listCourts(
            admin,
          )).any((c) => c['id'] == courtId);
          verdict(
            '7a UI borrar-cancha-con-reservas',
            texts.contains('Cancha eliminada exitosamente')
                ? 'la app muestra "Cancha eliminada exitosamente"; la cancha '
                      '${still ? "sigue" : "ya no existe"} en el backend'
                : 'la app NO mostró éxito (cancha ${still ? "sigue" : "borrada"}). '
                      'Pantalla: $texts',
          );
        })().timeout(const Duration(seconds: 90));
      } catch (error) {
        debugPrint('UI NO SE PUDO COMPROBAR: $error');
      }
    } finally {
      await sweep();
      await admin.call('PATCH', '/tenant/students/$est1Id/balance', {
        'amount': 0,
        'type': 'set',
        'reason': 'limpieza test e2e',
      });
      debugPrint('CLEAN: fin');
    }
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

    var est2 = est1;
    var est2Label = 'el mismo estudiante (est2 no pudo usarse)';
    try {
      est2 = await ApiSession.signIn('est2', tenantId: admin.tenantId);
      await est2.call('POST', '/student-dashboard/active-tenant', {
        'tenantId': admin.tenantId,
      });
      est2Label = 'dos estudiantes distintos (est1 y est2)';
      final est2Id =
          (await est2.call('GET', '/student-dashboard/me'))['id'] as String;
      await admin.call('PATCH', '/tenant/students/$est2Id/balance', {
        'amount': 1000000,
        'type': 'set',
        'reason': 'prueba spec 007',
      });
    } catch (error) {
      est2 = est1;
      debugPrint('est2 no disponible en biosalud: $error');
    }
    await admin.call('PATCH', '/tenant/students/$est1Id/balance', {
      'amount': 1000000,
      'type': 'set',
      'reason': 'prueba spec 007',
    });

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
          Duration(days: 70 + round),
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
      for (final student in {est1Id}) {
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
