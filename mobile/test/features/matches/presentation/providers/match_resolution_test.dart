import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/features/matches/domain/models/pending_match.dart';
import 'package:tennis_management/features/matches/domain/repositories/match_repository.dart';
import 'package:tennis_management/features/matches/presentation/providers/match_providers.dart';
import 'package:tennis_management/features/ranking/presentation/widgets/pending_matches_panel.dart';

class MockMatchRepository extends Mock implements MatchRepository {}

void main() {
  const incoming = PendingMatch(
    id: 'm1',
    opponentName: 'Ana',
    iWon: false,
    score: '6-2',
    canConfirm: true,
  );
  const outgoing = PendingMatch(
    id: 'm2',
    opponentName: 'Beto',
    iWon: true,
    score: '6-4',
    canConfirm: false,
  );

  testWidgets('should confirm only the results reported by the rival', (
    tester,
  ) async {
    final matches = MockMatchRepository();
    when(
      () => matches.getPendingMatches(),
    ).thenAnswer((_) async => [incoming, outgoing]);
    when(
      () => matches.resolveMatch('m1', confirm: true),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [matchRepositoryProvider.overrideWithValue(matches)],
        child: const MaterialApp(home: Scaffold(body: PendingMatchesPanel())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Perdiste contra Ana (6-2)'), findsOneWidget);
    expect(find.text('Esperando confirmación de Beto'), findsOneWidget);
    expect(find.text('Confirmar'), findsOneWidget);

    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    verify(() => matches.resolveMatch('m1', confirm: true)).called(1);
    expect(find.text('Resultado confirmado'), findsOneWidget);
  });
}
