import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tennis_management/core/router/app_router.dart';
import 'package:tennis_management/features/matches/presentation/screens/report_match_screen.dart';
import 'package:tennis_management/features/ranking/domain/models/user_ranking.dart';
import 'package:tennis_management/features/ranking/presentation/screens/ranking_screen.dart';
import 'package:tennis_management/features/ranking/presentation/widgets/ranking_podium.dart';
import 'package:tennis_management/features/ranking/presentation/widgets/ranking_tile.dart';
import 'package:tennis_management/main_common.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Ranking de punta a punta en el club biosalud: el alumno reporta, el rival
/// confirma o rechaza, profesor y administrador registran directo, y las
/// pestañas ELO y La Raza reflejan cada cambio (K=32, inicio 1200).
///
/// La base es compartida y no hay API para borrar partidos: solo registra
/// resultados entre est1 y est2 y deja una línea `DATA:` por cada uno.
const _eloTab = 'Nivel (ELO)';
const _raceTab = 'La Raza (Mensual)';
const _sent = 'Resultado enviado. Tu rival debe confirmarlo';
const _recorded = 'Resultado registrado exitosamente';
const _emptyScore = 'Por favor ingresa el marcador (ej: 6-2, 6-4)';
const _score = '6-2, 6-4';

typedef _Row = ({String userId, String name, int position, int elo, int race});

void main() {
  initE2eBinding();

  final sessions = <String, ApiSession>{};
  final ids = <String, String>{};
  final names = <String, String>{};

  ApiSession student() => sessions['admin1']!;

  Future<List<_Row>> ranking(String type) async {
    final list = await student().call('GET', '/ranking/$type') as List;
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

  String userOf(String userId) =>
      ids.entries.where((e) => e.value == userId).firstOrNull?.key ?? userId;

  Future<List<Map<String, dynamic>>> pendingOf(String user) async =>
      ((await sessions[user]!.call('GET', '/matches/pending')) as List)
          .cast<Map<String, dynamic>>();

  /// Cierra lo que haya quedado pendiente de una ejecución anterior.
  Future<void> clearPending() async {
    for (final user in ['est1', 'est2']) {
      for (final match in await pendingOf(user)) {
        if (match['canConfirm'] == true) {
          await sessions[user]!.call('POST', '/matches/${match['id']}/reject');
        }
      }
    }
  }

  Map<String, Object?> matchBody(String winner, String loser) => {
    'winnerId': ids[winner],
    'loserId': ids[loser],
    'score': _score,
  };

  Future<void> ensurePlayers() async {
    final rows = await ranking('elo');
    if (rowOf(rows, ids['est1']!) != null &&
        rowOf(rows, ids['est2']!) != null) {
      return;
    }
    await sessions['admin1']!.call(
      'POST',
      '/matches',
      matchBody('est1', 'est2'),
    );
    debugPrint('DATA: partido por API est1 vence a est2 $_score');
  }

  List<UserRanking> shownPlayers(WidgetTester tester) => [
    ...?tester
        .widgetList<RankingPodium>(find.byType(RankingPodium))
        .firstOrNull
        ?.topPlayers,
    ...tester
        .widgetList<RankingTile>(find.byType(RankingTile))
        .map((tile) => tile.player),
  ];

  Finder tileOf(String userId) => find.byWidgetPredicate(
    (w) => w is RankingTile && w.player.userId == userId,
  );

  /// Compara la pestaña visible con la API: orden, puntajes y barra propia.
  Future<List<_Row>> checkTab(
    WidgetTester tester,
    String type,
    String me,
  ) async {
    await waitFor(tester, find.byType(RankingPodium));
    final rows = await ranking(type);
    int score(_Row row) => type == 'elo' ? row.elo : row.race;
    final shown = shownPlayers(tester);
    expect(
      [for (final p in shown) p.score.toInt()],
      [for (final row in rows) score(row)],
      reason: 'puntajes $type',
    );
    expect([
      for (final p in shown) p.userId,
    ], unorderedEquals([for (final row in rows) row.userId]));
    expect(
      [for (final p in shown) p.position],
      [for (var i = 1; i <= rows.length; i++) i],
    );
    for (var i = 1; i < rows.length; i++) {
      expect(score(rows[i - 1]), greaterThanOrEqualTo(score(rows[i])));
    }
    for (final player in shown.where((p) => p.position > 3)) {
      for (final text in [
        '${player.position}°',
        player.name,
        player.formattedScore,
      ]) {
        expect(
          find.descendant(of: tileOf(player.userId), matching: find.text(text)),
          findsOneWidget,
        );
      }
    }
    final mine = shown.where((p) => p.userId == ids[me]).firstOrNull;
    if (mine != null) {
      expect(mine.isCurrentUser, isTrue);
      expect(find.text('Tu posición: ${mine.position}°'), findsOneWidget);
    }
    debugPrint(
      'CHECK $type: ${[for (final r in rows) '${userOf(r.userId)}=${score(r)}']}',
    );
    return rows;
  }

  Future<void> openRankingFromHome(WidgetTester tester) async {
    await tap(tester, find.text('Ranking'));
    await waitFor(tester, find.byType(RankingScreen));
  }

  Future<void> closeRanking(WidgetTester tester) async {
    await back(tester);
    await waitUntilGone(tester, find.byType(RankingScreen));
  }

  /// Toca a [user] en la tabla, esté en el podio o en la lista.
  Future<void> tapPlayer(WidgetTester tester, String user) async {
    await waitFor(tester, find.byType(RankingPodium));
    final id = ids[user]!;
    if (tileOf(id).evaluate().isNotEmpty) {
      await tap(tester, tileOf(id));
    } else {
      final rows = await ranking('elo');
      final firstName = names[user]!.split(' ').first;
      final sameName = [
        for (final position in [2, 1, 3])
          for (final row in rows)
            if (row.position == position &&
                row.name.split(' ').first == firstName)
              row.userId,
      ];
      final matches = find.descendant(
        of: find.byType(RankingPodium),
        matching: find.text(firstName),
      );
      await tap(tester, matches.at(sameName.indexOf(id)));
    }
    await waitFor(tester, find.byType(ReportMatchScreen));
  }

  Future<void> pickOpponent(WidgetTester tester, String user) async {
    await tap(tester, find.text('Registrar partido'));
    await waitFor(tester, find.text('¿Contra quién jugaste?'));
    expect(find.text(names['prof1'] ?? 'prof1'), findsNothing);
    await tap(tester, find.text(names[user]!));
    await waitFor(tester, find.byType(ReportMatchScreen));
  }

  Future<void> submit(WidgetTester tester, String score) async {
    await tap(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), score);
    await wait(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester);
    await tap(tester, find.text('Confirmar Resultado'));
  }

  Future<void> expectMessage(WidgetTester tester, String message) async {
    await waitFor(tester, find.text(message));
    await waitUntilGone(tester, find.text(message));
  }

  void expectResult(
    List<_Row> before,
    List<_Row> after, {
    required String winner,
    required String loser,
    bool bonus = false,
  }) {
    final won = rowOf(before, ids[winner]!)!;
    final lost = rowOf(before, ids[loser]!)!;
    double expected(int mine, int other) =>
        1 / (1 + pow(10, (other - mine) / 400));
    final winnerAfter = rowOf(after, ids[winner]!)!;
    final loserAfter = rowOf(after, ids[loser]!)!;
    expect(
      winnerAfter.elo,
      won.elo + (32 * (1 - expected(won.elo, lost.elo))).round(),
      reason: 'ELO ganador',
    );
    expect(
      loserAfter.elo,
      lost.elo + (32 * (0 - expected(lost.elo, won.elo))).round(),
      reason: 'ELO perdedor',
    );
    expect(winnerAfter.race, won.race + (bonus ? 75 : 25));
    expect(loserAfter.race, lost.race + (bonus ? 38 : 10));
  }

  /// est1 reporta una victoria: queda pendiente y no suma.
  Future<void> studentReports(
    WidgetTester tester, {
    required bool fromTable,
  }) async {
    await login(tester, 'est1', 'Mi Balance');
    await openRankingFromHome(tester);
    final before = await ranking('elo');
    if (fromTable) {
      await tapPlayer(tester, 'est2');
    } else {
      await pickOpponent(tester, 'est2');
    }
    expect(find.text('¿Es de Torneo?'), findsNothing);
    expect(find.text('¿Fue en horario valle?'), findsNothing);
    for (final score in ['', '   ']) {
      await submit(tester, score);
      await expectMessage(tester, _emptyScore);
    }
    debugPrint('DATA: reporte de est1 (vence a est2) $_score');
    await submit(tester, _score);
    await waitFor(tester, find.text(_sent));
    await waitUntilGone(tester, find.byType(ReportMatchScreen));
    await waitUntilGone(tester, find.text(_sent));
    await waitFor(
      tester,
      find.text('Esperando confirmación de ${names['est2']}'),
    );
    expect(find.text('Confirmar'), findsNothing);
    expect(await ranking('elo'), before, reason: 'pendiente no suma');

    final again = await sessions['est1']!.send(
      'POST',
      '/matches',
      matchBody('est1', 'est2'),
    );
    expect(again.status, 409);
    final id = (await pendingOf('est1')).single['id'];
    final own = await sessions['est1']!.send('POST', '/matches/$id/confirm');
    expect(own.status, 404, reason: 'no se puede confirmar lo propio');
    await shot(tester, 'ranking-pendiente');
    await closeRanking(tester);
    await logout(tester);
  }

  Future<void> rivalResolves(
    WidgetTester tester, {
    required bool confirm,
  }) async {
    await login(tester, 'est2', 'Mi Balance');
    final before = await ranking('elo');
    await openRankingFromHome(tester);
    await waitFor(
      tester,
      find.text('Perdiste contra ${names['est1']} ($_score)'),
    );
    await tap(tester, find.text(confirm ? 'Confirmar' : 'Rechazar'));
    await expectMessage(
      tester,
      confirm ? 'Resultado confirmado' : 'Resultado rechazado',
    );
    await waitUntilGone(tester, find.textContaining('Perdiste contra'));
    final after = await ranking('elo');
    if (confirm) {
      expectResult(before, after, winner: 'est1', loser: 'est2');
    } else {
      expect(after, before, reason: 'rechazado no suma');
    }
    await checkTab(tester, 'elo', 'est2');
    await tap(tester, find.text(_raceTab));
    await checkTab(tester, 'race', 'est2');
    await shot(tester, 'ranking-${confirm ? 'confirmado' : 'rechazado'}');
    await closeRanking(tester);
    await logout(tester);
  }

  Future<void> pickPlayer(WidgetTester tester, int field, String user) async {
    await tap(tester, find.byType(DropdownButtonFormField<String>).at(field));
    await tap(tester, find.text(names[user]!).last);
  }

  /// Profesor y administrador entran por su tarjeta y registran con bonos.
  Future<void> staffRecords(
    WidgetTester tester,
    String user,
    String home, {
    required bool fromTable,
  }) async {
    await login(tester, user, home);
    await openRankingFromHome(tester);
    await checkTab(tester, 'elo', user);
    expect(find.textContaining('Tu posición'), findsNothing);
    final before = await ranking('elo');

    if (fromTable) {
      await tapPlayer(tester, 'est2');
      await pickPlayer(tester, 1, 'est1');
    } else {
      await tap(tester, find.text('Registrar partido'));
      await waitFor(tester, find.byType(ReportMatchScreen));
      await submit(tester, _score);
      await expectMessage(tester, 'Elige dos jugadores distintos');
      await pickPlayer(tester, 0, 'est2');
      await pickPlayer(tester, 1, 'est1');
    }
    await tap(tester, find.text('¿Fue en horario valle?'));
    await tap(tester, find.text('¿Es de Torneo?'));
    debugPrint('DATA: $user registra est2 vence a est1 $_score con bonos');
    await submit(tester, _score);
    await waitFor(tester, find.text(_recorded));
    await waitUntilGone(tester, find.byType(ReportMatchScreen));
    await waitUntilGone(tester, find.text(_recorded));

    expectResult(
      before,
      await ranking('elo'),
      winner: 'est2',
      loser: 'est1',
      bonus: true,
    );
    await checkTab(tester, 'elo', user);
    await tap(tester, find.text(_raceTab));
    await checkTab(tester, 'race', user);
    await shot(tester, 'ranking-$user');
    await closeRanking(tester);
    await logout(tester);
  }

  Future<void> apiRules() async {
    final student = sessions['est1']!;
    final before = await ranking('elo');
    for (final (body, status) in [
      (matchBody('est1', 'est1'), 400),
      (matchBody('est1', 'prof1'), 400),
      ({'winnerId': ids['est1'], 'loserId': ids['est2']}, 400),
      (matchBody('est2', 'prof1'), 403),
    ]) {
      final response = await student.send('POST', '/matches', body);
      expect(response.status, status, reason: '$body');
    }
    final noClub = await ApiSession.signIn('est1');
    expect((await noClub.send('GET', '/ranking/elo')).status, 400);
    expect(await ranking('elo'), before, reason: 'no debe cambiar nada');
    expect([
      for (final row in before) row.userId,
    ], isNot(contains(ids['prof1'])));
  }

  GoRouter router(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(TennisManagementApp)),
  ).read(appRouterProvider);

  testWidgets('ranking: reportar, confirmar, rechazar y registrar por rol', (
    tester,
  ) async {
    final errors = captureAppErrors();
    await startApp(tester);
    final restore = <Future<void> Function()>[];
    Object? failure;
    try {
      final admin = await ApiSession.signIn('admin1');
      final club = await admin.call('GET', '/tenant/me') as Map;
      final tenantId = (club['id'] ?? club['_id']) as String;
      for (final user in ['est1', 'est2', 'prof1', 'admin1']) {
        final session = await ApiSession.signIn(user, tenantId: tenantId);
        sessions[user] = session;
        if (user == 'admin1') continue;
        final token = await session.idToken();
        final verified = await session.call('POST', '/auth/firebase/verify', {
          'idToken': token,
        });
        ids[user] = verified['user']['id'] as String;
      }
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
          in await sessions['admin1']!.call('GET', '/matches/opponents')
              as List) {
        for (final user in ['est1', 'est2']) {
          if (player['userId'] == ids[user]) {
            names[user] = player['name'] as String;
          }
        }
        expect(player['userId'], isNot(ids['prof1']));
      }
      expect(names.keys, containsAll(['est1', 'est2']));

      await clearPending();
      await ensurePlayers();
      await apiRules();
      debugPrint('CHECK reglas-api: ok');

      await studentReports(tester, fromTable: false);
      debugPrint('CHECK reporte: ok');
      await rivalResolves(tester, confirm: true);
      debugPrint('CHECK confirmar: ok');
      await studentReports(tester, fromTable: true);
      await rivalResolves(tester, confirm: false);
      debugPrint('CHECK rechazar: ok');

      await staffRecords(tester, 'prof1', 'Cobrado total', fromTable: false);
      debugPrint('CHECK profesor: ok');
      await staffRecords(tester, 'admin1', 'Accesos Rápidos', fromTable: true);
      debugPrint('CHECK admin: ok');

      expect(find.text(_eloTab), findsNothing);
      router(tester).go('/ranking');
      await waitFor(tester, find.text('Inicia sesión en tu cuenta'));
      expect(find.byType(RankingScreen), findsNothing);
      debugPrint('CHECK sin-sesion: ok');
    } catch (error, stack) {
      failure = '$error\n$stack';
      debugPrint('FLOW-ERROR: $failure', wrapWidth: 100000);
      debugPrint('FLOW-SCREEN: ${screenTexts(tester)}', wrapWidth: 100000);
    } finally {
      for (final action in restore) {
        await action();
      }
    }

    debugPrint('CHECK errores-de-app: ${errors.length}');
    expect(failure, isNull);
    expect(errors, isEmpty);
  });
}
