import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/features/matches/domain/models/club_pending_match.dart';
import 'package:tennis_management/features/matches/domain/repositories/match_repository.dart';
import 'package:tennis_management/features/matches/presentation/providers/match_providers.dart';
import 'package:tennis_management/features/matches/presentation/widgets/club_pending_matches_panel.dart';

class MockMatchRepository extends Mock implements MatchRepository {}

void main() {
  final pending = ClubPendingMatch(
    id: 'm1',
    winnerName: 'Ana',
    loserName: 'Beto',
    score: '6-4',
    reportedByName: 'Ana',
    reportedAt: DateTime.utc(2026, 12, 26, 10),
    hoursWaiting: 50,
  );

  Widget buildPanel(MockMatchRepository matches) => ProviderScope(
    overrides: [matchRepositoryProvider.overrideWithValue(matches)],
    child: const MaterialApp(home: Scaffold(body: ClubPendingMatchesPanel())),
  );

  testWidgets('should stay hidden when there are no pending matches', (
    tester,
  ) async {
    final matches = MockMatchRepository();
    when(
      () => matches.getClubPendingMatches(),
    ).thenAnswer((_) async => <ClubPendingMatch>[]);

    await tester.pumpWidget(buildPanel(matches));
    await tester.pumpAndSettle();

    expect(find.text('Partidos por validar'), findsNothing);
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('should stay hidden when loading fails', (tester) async {
    final matches = MockMatchRepository();
    when(
      () => matches.getClubPendingMatches(),
    ).thenThrow(Exception('No permitido'));

    await tester.pumpWidget(buildPanel(matches));
    await tester.pumpAndSettle();

    expect(find.text('Partidos por validar'), findsNothing);
  });

  testWidgets('should show pending match details and confirm it', (
    tester,
  ) async {
    final matches = MockMatchRepository();
    when(
      () => matches.getClubPendingMatches(),
    ).thenAnswer((_) async => [pending]);
    when(
      () => matches.resolveMatch('m1', confirm: true),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(buildPanel(matches));
    await tester.pumpAndSettle();

    expect(find.text('Partidos por validar'), findsOneWidget);
    expect(find.text('Ana vs Beto (6-4)'), findsOneWidget);
    expect(find.text('Reportó: Ana · hace 50 h'), findsOneWidget);
    expect(find.text('50 h sin respuesta'), findsOneWidget);

    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    verify(() => matches.resolveMatch('m1', confirm: true)).called(1);
    expect(find.text('Resultado confirmado'), findsOneWidget);
  });

  testWidgets('should reject a pending match', (tester) async {
    final matches = MockMatchRepository();
    when(
      () => matches.getClubPendingMatches(),
    ).thenAnswer((_) async => [pending]);
    when(
      () => matches.resolveMatch('m1', confirm: false),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(buildPanel(matches));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rechazar'));
    await tester.pumpAndSettle();

    verify(() => matches.resolveMatch('m1', confirm: false)).called(1);
    expect(find.text('Resultado rechazado'), findsOneWidget);
  });

  testWidgets('should show the error when resolving fails', (tester) async {
    final matches = MockMatchRepository();
    when(
      () => matches.getClubPendingMatches(),
    ).thenAnswer((_) async => [pending]);
    when(
      () => matches.resolveMatch('m1', confirm: true),
    ).thenThrow(Exception('No permitido'));

    await tester.pumpWidget(buildPanel(matches));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(
      find.text('No se pudo guardar el resultado. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(find.textContaining('No permitido'), findsNothing);
  });
}
