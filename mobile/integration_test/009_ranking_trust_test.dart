import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Spec 009 de punta a punta en el emulador Android (backend local en 3012):
/// A) un pendiente antes de 48 h no lo ve ni lo confirma el admin, el rival lo
///    rechaza a `disputed` y el ELO no cambia;
/// B) un pendiente vencido aparece en la bandeja "Partidos por validar" del
///    inicio del admin y al confirmarlo aplica el ranking;
/// C) torneos: mutaciones 403 para alumnos/profesores, libro solo lectura para
///    alumnos, 404 entre clubes y edición/creación del admin.
///
/// Ejecutar desde la raíz del repo:
///   1) Terminal A (vence el pendiente de prueba en Atlas):
///      node mobile/integration_test/tools/e2e_009_db.js expire
///   2) Terminal B (desde `mobile/`):
/// ```sh
///      flutter test integration_test/009_ranking_trust_test.dart --flavor prod \
///        -d emulator-5554 \
///        --dart-define=API_BASE_URL=http://10.0.2.2:3012/api \
///        --dart-define=TEST_USER_PASSWORD='<contraseña>'
/// ```
///   3) Limpieza al terminar:
///      node mobile/integration_test/tools/e2e_009_db.js cleanup
///
/// El watcher solo modifica el partido pendiente de marcador '9-7, 7-5' y la
/// limpieza solo borra torneos que empiezan por 'E2E 009'.
const _scoreRejected = '6-4, 6-3';
const _scoreExpired = '9-7, 7-5';
const _bogusId = '64b7f0f0f0f0f0f0f0f0f0f0';

typedef _Row = ({String userId, String name, int position, int elo, int race});

void main() {
  initE2eBinding();

  final sessions = <String, ApiSession>{};
  final ids = <String, String>{};
  final names = <String, String>{};

  Future<List<_Row>> ranking(String type) async {
    final list =
        await sessions['admin1']!.call('GET', '/ranking/$type') as List;
    return [
      for (final item in list)
        (
          userId: item['userId'] as String,
          name: item['userName'] as String,
          position: item['position'] as int,
          elo: (item['eloScore'] as num).toInt(),
          race: (item['monthlyRacePoints'] as num).toInt(),
        ),
    ];
  }

  _Row? rowOf(List<_Row> rows, String userId) =>
      rows.where((row) => row.userId == userId).firstOrNull;

  Future<List<Map<String, dynamic>>> clubPending() async =>
      ((await sessions['admin1']!.call('GET', '/matches/pending?scope=club'))
              as List)
          .cast<Map<String, dynamic>>();

  Future<List<Map<String, dynamic>>> pendingOf(String user) async =>
      ((await sessions[user]!.call('GET', '/matches/pending')) as List)
          .cast<Map<String, dynamic>>();

  /// Cierra los pendientes de est1/est2 que hayan quedado de ejecuciones previas.
  Future<void> clearPending({bool quiet = false}) async {
    for (final user in ['est1', 'est2']) {
      try {
        for (final match in await pendingOf(user)) {
          if (match['canConfirm'] == true) {
            final result = await sessions[user]!.send(
              'POST',
              '/matches/${match['id']}/reject',
            );
            if (!quiet) {
              debugPrint(
                'CLEAN: rechazar pendiente ${match['id']} -> ${result.status}',
              );
            }
          }
        }
      } catch (error) {
        debugPrint('CLEAN-ERROR: rechazar pendientes de $user: $error');
      }
    }
  }

  Future<void> ensurePlayers() async {
    final rows = await ranking('elo');
    if (rowOf(rows, ids['est1']!) != null &&
        rowOf(rows, ids['est2']!) != null) {
      return;
    }
    await sessions['admin1']!.call('POST', '/matches', {
      'winnerId': ids['est1'],
      'loserId': ids['est2'],
      'score': '6-1, 6-1',
    });
    debugPrint('DATA: partido base por API est1 vence a est2 6-1, 6-1');
  }

  String matchIdOf(dynamic response) {
    final match = (response as Map)['match'] as Map;
    return (match['id'] ?? match['_id']) as String;
  }

  testWidgets('spec 009: confianza en ranking y torneos', (tester) async {
    final errors = captureAppErrors();
    await startApp(tester);
    final restore = <Future<void> Function()>[];
    Object? failure;

    try {
      final admin = await ApiSession.signIn('admin1');
      final club = await admin.call('GET', '/tenant/me') as Map;
      final tenantId = (club['id'] ?? club['_id']) as String;
      admin.tenantId = tenantId;
      sessions['admin1'] = admin;
      for (final user in ['est1', 'est2', 'prof1']) {
        final session = await ApiSession.signIn(user, tenantId: tenantId);
        sessions[user] = session;
        final token = await session.idToken();
        final verified = await session.call('POST', '/auth/firebase/verify', {
          'idToken': token,
        });
        ids[user] = verified['user']['id'] as String;
      }
      final admin2 = await ApiSession.signIn('admin2');
      final otherClub = await admin2.call('GET', '/tenant/me') as Map;
      admin2.tenantId = (otherClub['id'] ?? otherClub['_id']) as String;
      sessions['admin2'] = admin2;

      for (final (user, role) in [
        ('est1', 'student'),
        ('est2', 'student'),
        ('prof1', 'professor'),
      ]) {
        final path = '/$role-dashboard/active-tenant';
        final current = await sessions[user]!.send('GET', path);
        final previous = current.status == 200
            ? (current.body as Map)['tenantId'] as String?
            : null;
        await sessions[user]!.call('POST', path, {'tenantId': tenantId});
        if (previous != null && previous != tenantId) {
          restore.add(
            () => sessions[user]!.call('POST', path, {'tenantId': previous}),
          );
        }
      }

      for (final player
          in await admin.call('GET', '/matches/opponents') as List) {
        for (final user in ['est1', 'est2']) {
          if (player['userId'] == ids[user]) {
            names[user] = player['name'] as String;
          }
        }
      }
      expect(names.keys, containsAll(['est1', 'est2']));
      debugPrint('DATA: club=$tenantId otroClub=${admin2.tenantId}');

      await clearPending();
      await ensurePlayers();

      // A) Pendiente antes de 48 h: el admin no lo ve ni puede confirmarlo.
      {
        final before = await ranking('elo');
        final created =
            await sessions['est1']!.call('POST', '/matches', {
                  'winnerId': ids['est1'],
                  'loserId': ids['est2'],
                  'score': _scoreRejected,
                })
                as Map;
        final id = matchIdOf(created);
        expect(created['rankingChanges'], isNull);
        expect((created['match'] as Map)['status'], 'pending');
        debugPrint('DATA: pendiente A $id $_scoreRejected');

        expect(
          [for (final m in await clubPending()) m['id']],
          isNot(contains(id)),
          reason: 'antes de 48 h no aparece en scope=club',
        );
        expect(
          (await sessions['admin1']!.send(
            'POST',
            '/matches/$id/confirm',
          )).status,
          404,
          reason: 'admin no confirma antes de 48 h',
        );
        expect(
          (await sessions['est1']!.send('POST', '/matches/$id/confirm')).status,
          404,
          reason: 'el reportante no puede confirmar',
        );
        expect(
          (await sessions['prof1']!.send(
            'POST',
            '/matches/$id/confirm',
          )).status,
          403,
          reason: 'profesor no arbitra',
        );
        expect(await ranking('elo'), before, reason: 'pendiente no suma');

        final rejected = await sessions['est2']!.send(
          'POST',
          '/matches/$id/reject',
        );
        expect(rejected.status, 200);
        expect((rejected.body['match'] as Map)['status'], 'disputed');
        expect(rejected.body['rankingChanges'], isNull);

        for (final (user, action) in [
          ('est2', 'confirm'),
          ('est2', 'reject'),
          ('admin1', 'confirm'),
        ]) {
          final again = await sessions[user]!.send(
            'POST',
            '/matches/$id/$action',
          );
          expect(again.status, 404, reason: '$user $action repetido');
        }
        expect(await ranking('elo'), before, reason: 'disputado no suma');
        debugPrint('CHECK 009-a-pendiente-antes-48h: ok');
      }

      // B) Pendiente vencido: el watcher externo lo vence en Atlas.
      {
        final created =
            await sessions['est1']!.call('POST', '/matches', {
                  'winnerId': ids['est1'],
                  'loserId': ids['est2'],
                  'score': _scoreExpired,
                })
                as Map;
        final id = matchIdOf(created);
        expect(created['rankingChanges'], isNull);
        expect((created['match'] as Map)['status'], 'pending');
        debugPrint('DATA: pendiente B $id $_scoreExpired');

        Map<String, dynamic>? expired;
        for (var i = 0; i < 60 && expired == null; i++) {
          final list = await clubPending();
          expired = list.where((m) => m['id'] == id).firstOrNull;
          if (expired == null) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
        }
        expect(
          expired,
          isNotNull,
          reason: 'watcher debe vencer el pendiente B',
        );
        expect(expired!['score'], _scoreExpired);
        expect(
          (expired['hoursWaiting'] as num).toInt(),
          greaterThanOrEqualTo(48),
          reason: 'hoursWaiting',
        );
        expect(expired['winnerName'], names['est1']);
        expect(expired['loserName'], names['est2']);
        expect(expired['reportedByName'], names['est1']);
        debugPrint(
          'DATA: vencido B $id horas=${expired['hoursWaiting']} '
          'reportó=${expired['reportedByName']}',
        );

        expect(
          (await sessions['est1']!.send('POST', '/matches/$id/confirm')).status,
          404,
          reason: 'est1 reportante no confirma por vía admin',
        );
        expect(
          (await sessions['prof1']!.send(
            'POST',
            '/matches/$id/confirm',
          )).status,
          403,
          reason: 'prof1 no confirma por vía admin',
        );

        final before = await ranking('elo');
        expect(
          rowOf(before, ids['est1']!),
          isNotNull,
          reason: 'est1 debe tener fila ELO',
        );
        expect(rowOf(before, ids['est2']!), isNotNull);

        await login(tester, 'admin1', 'Día a día');
        await waitFor(tester, find.text('Partidos por validar'));
        await waitFor(tester, find.textContaining(_scoreExpired));
        expect(find.textContaining('Reportó: ${names['est1']}'), findsWidgets);
        expect(find.textContaining('h sin respuesta'), findsWidgets);
        expect(
          find.textContaining('${names['est1']} vs ${names['est2']}'),
          findsWidgets,
        );
        debugPrint('DATA: bandeja admin muestra $id');

        final confirmButton = inCardWith(_scoreExpired, find.text('Confirmar'));
        await waitFor(tester, confirmButton);
        await Scrollable.ensureVisible(
          tester.element(confirmButton),
          alignment: 0.5,
          duration: const Duration(milliseconds: 200),
        );
        await wait(tester, 1);
        debugPrint('DATA: confirmar en ${tester.getCenter(confirmButton)}');
        await tester.tap(confirmButton);
        await waitFor(tester, find.text('Resultado confirmado'));
        await waitUntilGone(tester, find.text('Resultado confirmado'));
        await waitUntilGone(tester, find.text('Partidos por validar'));
        await waitUntilGone(tester, find.textContaining(_scoreExpired));

        final after = await ranking('elo');
        final winnerBefore = rowOf(before, ids['est1']!)!;
        final loserBefore = rowOf(before, ids['est2']!)!;
        final winnerAfter = rowOf(after, ids['est1']!)!;
        final loserAfter = rowOf(after, ids['est2']!)!;
        expect(
          winnerAfter.elo,
          greaterThan(winnerBefore.elo),
          reason: 'ELO ganador sube',
        );
        expect(
          loserAfter.elo,
          lessThan(loserBefore.elo),
          reason: 'ELO perdedor baja',
        );
        expect(
          [for (final m in await clubPending()) m['id']],
          isNot(contains(id)),
          reason: 'ya no está en la bandeja del club',
        );
        debugPrint(
          'CHECK 009-b-vencido-y-bandeja: ok '
          'elo est1 ${winnerBefore.elo}->${winnerAfter.elo} '
          'est2 ${loserBefore.elo}->${loserAfter.elo}',
        );
        await logout(tester);
      }

      // C) Torneos: permisos y aislamiento por club.
      {
        final mutations = <(String, String, Map<String, Object?>?)>[
          ('POST', '/tournaments', {'name': 'intento'}),
          ('PATCH', '/tournaments/$_bogusId', {'name': 'intento'}),
          (
            'POST',
            '/tournaments/$_bogusId/categories/$_bogusId/generate-bracket',
            {},
          ),
          (
            'POST',
            '/tournaments/$_bogusId/matches/$_bogusId/result',
            {'winnerId': ids['est1'], 'score': '6-0, 6-0'},
          ),
          (
            'POST',
            '/tournaments/$_bogusId/categories/$_bogusId/generate-groups',
            {},
          ),
          (
            'PUT',
            '/tournaments/$_bogusId/categories/$_bogusId/groups/move-participant',
            {},
          ),
          (
            'PUT',
            '/tournaments/$_bogusId/categories/$_bogusId/groups/swap-participants',
            {},
          ),
          (
            'POST',
            '/tournaments/$_bogusId/categories/$_bogusId/groups/lock',
            {},
          ),
          (
            'POST',
            '/tournaments/$_bogusId/categories/$_bogusId/groups/matches/$_bogusId/result',
            {'winnerId': ids['est1'], 'score': '6-0, 6-0'},
          ),
          (
            'POST',
            '/tournaments/$_bogusId/categories/$_bogusId/advance-to-knockout',
            {},
          ),
          (
            'DELETE',
            '/tournaments/$_bogusId/categories/$_bogusId/bracket',
            null,
          ),
          (
            'DELETE',
            '/tournaments/$_bogusId/categories/$_bogusId/groups',
            null,
          ),
        ];
        for (final user in ['est1', 'prof1']) {
          for (final (method, path, body) in mutations) {
            final response = await sessions[user]!.send(method, path, body);
            expect(
              response.status,
              403,
              reason: '$user $method $path -> ${response.status}',
            );
          }
          debugPrint('DATA: $user bloqueado en ${mutations.length} mutaciones');
        }

        final stamp = DateTime.now().millisecondsSinceEpoch;
        final name = 'E2E 009 $stamp';
        final start = DateTime.now().toUtc().add(const Duration(days: 1));
        final end = start.add(const Duration(days: 2));
        final createdT = await sessions['admin1']!.send(
          'POST',
          '/tournaments',
          {
            'name': name,
            'description': 'torneo de prueba integración 009',
            'startDate': start.toIso8601String(),
            'endDate': end.toIso8601String(),
            'categories': [
              {
                'name': 'Masculina',
                'gender': 'MALE',
                'format': 'SINGLE_ELIMINATION',
              },
            ],
          },
        );
        expect(createdT.status, 201, reason: '${createdT.body}');
        final tournamentId =
            ((createdT.body as Map)['id'] ?? createdT.body['_id']) as String;
        debugPrint('DATA: torneo 009 $tournamentId $name');

        final read = await sessions['est1']!.send(
          'GET',
          '/tournaments/$tournamentId',
        );
        expect(read.status, 200);
        final list =
            await sessions['est1']!.call('GET', '/tournaments') as List;
        expect([
          for (final item in list) item['id'] ?? item['_id'],
        ], contains(tournamentId));
        expect(
          (await sessions['est1']!.send('PATCH', '/tournaments/$tournamentId', {
            'description': 'alumno no edita',
          })).status,
          403,
        );

        final otherGet = await sessions['admin2']!.send(
          'GET',
          '/tournaments/$tournamentId',
        );
        expect(otherGet.status, 404, reason: 'otro club GET');
        final otherPatch = await sessions['admin2']!.send(
          'PATCH',
          '/tournaments/$tournamentId',
          {'description': 'otro club edita'},
        );
        expect(otherPatch.status, 404, reason: 'otro club PATCH');
        final otherDelete = await sessions['admin2']!.send(
          'DELETE',
          '/tournaments/$tournamentId/categories/$_bogusId/bracket',
        );
        expect(otherDelete.status, 404, reason: 'otro club DELETE bracket');

        final patch = await sessions['admin1']!.send(
          'PATCH',
          '/tournaments/$tournamentId',
          {'description': 'editado por admin 009'},
        );
        expect(patch.status, 200, reason: '${patch.body}');
        expect((patch.body as Map)['description'], 'editado por admin 009');
        debugPrint('CHECK 009-c-torneos-api: ok');
      }
    } catch (error, stack) {
      failure = '$error\n$stack';
      debugPrint('FLOW-ERROR: $failure', wrapWidth: 100000);
      debugPrint('FLOW-SCREEN: ${screenTexts(tester)}', wrapWidth: 100000);
    } finally {
      await clearPending(quiet: true);
      for (final action in restore) {
        try {
          await action();
        } catch (error) {
          debugPrint('CLEAN-ERROR: restaurar centro activo: $error');
        }
      }
    }

    debugPrint('CHECK errores-de-app: ${errors.length}');
    expect(failure, isNull);
    expect(errors, isEmpty);
  });
}
