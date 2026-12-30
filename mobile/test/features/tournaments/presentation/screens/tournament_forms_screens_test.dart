import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/tournaments/domain/models/bracket_model.dart';
import 'package:tennis_management/features/tournaments/domain/models/group_stage_model.dart';
import 'package:tennis_management/features/tournaments/domain/models/tournament_model.dart';
import 'package:tennis_management/features/tournaments/domain/repositories/group_stage_repository.dart';
import 'package:tennis_management/features/tournaments/domain/repositories/tournament_repository.dart';
import 'package:tennis_management/features/tournaments/presentation/dialogs/group_match_result_dialog.dart';
import 'package:tennis_management/features/tournaments/presentation/dialogs/swap_player_dialog.dart';
import 'package:tennis_management/features/tournaments/presentation/providers/group_stage_provider.dart';
import 'package:tennis_management/features/tournaments/presentation/providers/tournaments_provider.dart';
import 'package:tennis_management/features/tournaments/presentation/screens/bracket_view_screen.dart';
import 'package:tennis_management/features/tournaments/presentation/screens/create_tournament_screen.dart';
import 'package:tennis_management/features/tournaments/presentation/screens/group_stage_config_screen.dart';
import 'package:tennis_management/features/tournaments/presentation/screens/group_stage_view_screen.dart';
import 'package:tennis_management/features/tournaments/presentation/widgets/tournament_match_result_dialog.dart';

import '../../../../helpers/large_text.dart';

class MockTournamentRepository extends Mock implements TournamentRepository {}

class MockGroupStageRepository extends Mock implements GroupStageRepository {}

const _longName = 'Valentina Rodríguez Castellanos';

GroupStandingModel _standing(String id) => GroupStandingModel(
  playerId: id,
  playerName: '$_longName $id',
  playerElo: 1200,
  position: 0,
  matchesPlayed: 3,
  wins: 2,
  draws: 0,
  losses: 1,
  points: 6,
  setsWon: 4,
  setsLost: 2,
  gamesWon: 30,
  gamesLost: 20,
  setDifference: 2,
  gameDifference: 10,
  qualifiedForKnockout: true,
);

GroupModel _group(String id) => GroupModel(
  id: id,
  name: 'Grupo $id',
  seed: 1,
  participants: const ['a', 'b'],
  matches: [
    GroupStageMatchModel(
      id: 'm$id',
      groupId: id,
      player1Id: 'a',
      player2Id: 'b',
    ),
    GroupStageMatchModel(
      id: 'n$id',
      groupId: id,
      player1Id: 'a',
      player2Id: 'b',
      winnerId: 'a',
      score: '6-4, 6-3',
    ),
  ],
  standings: [_standing('a'), _standing('b')],
);

void main() {
  Widget app(Widget screen, Brightness brightness) {
    final tournaments = MockTournamentRepository();
    final groups = MockGroupStageRepository();
    when(() => tournaments.getBracket('t', 'c')).thenAnswer(
      (_) async => BracketModel(
        id: 'b',
        tournamentId: 't',
        categoryId: 'c',
        matches: const [
          BracketMatchModel(
            id: 'm',
            round: 1,
            position: 1,
            player1Id: 'a',
            player1Name: _longName,
            player2Id: 'b',
            player2Name: _longName,
            winnerId: 'a',
            score: '6-4',
          ),
        ],
        status: BracketStatus.completed,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    when(
      () => groups.getGroupStage(tournamentId: 't', categoryId: 'c'),
    ).thenAnswer(
      (_) async => GroupStageModel(
        tournamentId: 't',
        categoryId: 'c',
        groups: [_group('A'), _group('B')],
        status: GroupStageStatus.draft,
      ),
    );
    return ProviderScope(
      overrides: [
        tournamentRepositoryProvider.overrideWithValue(tournaments),
        groupStageRepositoryProvider.overrideWithValue(groups),
        frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
        currentUserProvider.overrideWithValue(
          UserModel(
            id: 'u',
            email: 'u@test.com',
            name: 'U',
            role: 'tenant_admin',
          ),
        ),
      ],
      child: largeTextApp(screen, brightness),
    );
  }

  Future<void> scrollThrough(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  }

  for (final brightness in Brightness.values) {
    group('large text ${brightness.name}', () {
      testWidgets('create tournament with hybrid category', (tester) async {
        useSmallPhone(tester);
        await tester.pumpWidget(
          app(const CreateTournamentScreen(), brightness),
        );
        await tester.pumpAndSettle();

        final dropdown = find.byType(DropdownButtonFormField<TournamentFormat>);
        await tester.ensureVisible(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Híbrido (Grupos + Eliminación)').last);
        await tester.pumpAndSettle();

        expect(find.text('Método de Sorteo'), findsOneWidget);
        await scrollThrough(tester);
      });

      testWidgets('group stage config', (tester) async {
        useSmallPhone(tester);
        await tester.pumpWidget(
          app(
            const GroupStageConfigScreen(
              tournamentId: 't',
              categoryId: 'c',
              totalParticipants: 12,
            ),
            brightness,
          ),
        );
        await tester.pumpAndSettle();

        await scrollThrough(tester);
      });

      testWidgets('group stage tabs and reset dialog', (tester) async {
        useSmallPhone(tester);
        await tester.pumpWidget(
          app(
            const GroupStageViewScreen(
              tournamentId: 't',
              categoryId: 'c',
              isOrganizer: true,
            ),
            brightness,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byIcon(Icons.delete_outline));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('CANCELAR'));
        await tester.pumpAndSettle();

        for (final tab in ['Partidos', 'Clasificación']) {
          await tester.ensureVisible(find.text(tab));
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });

      testWidgets('bracket', (tester) async {
        useSmallPhone(tester);
        await tester.pumpWidget(
          app(
            const BracketViewScreen(tournamentId: 't', categoryId: 'c'),
            brightness,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('¡CAMPEÓN!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      final dialogs = <String, Widget>{
        'group result': GroupMatchResultDialog(
          tournamentId: 't',
          categoryId: 'c',
          match: _group('A').matches.first,
          playerNames: const {'a': _longName, 'b': _longName},
        ),
        'bracket result': const TournamentMatchResultDialog(
          match: BracketMatchModel(
            id: 'm',
            round: 1,
            position: 1,
            player1Id: 'a',
            player2Id: 'b',
          ),
          player1Name: _longName,
          player2Name: _longName,
        ),
        'swap': SwapPlayerDialog(
          currentPlayerId: 'a',
          currentGroupId: 'A',
          otherGroups: [_group('B')],
        ),
      };
      for (final entry in dialogs.entries) {
        testWidgets('${entry.key} dialog', (tester) async {
          useSmallPhone(tester);
          await tester.pumpWidget(app(Scaffold(body: entry.value), brightness));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        });
      }
    });
  }
}
