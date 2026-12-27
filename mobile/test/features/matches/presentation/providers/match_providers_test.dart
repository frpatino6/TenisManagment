import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/features/matches/domain/repositories/match_repository.dart';
import 'package:tennis_management/features/matches/presentation/providers/match_providers.dart';
import 'package:tennis_management/features/ranking/domain/models/user_ranking.dart';
import 'package:tennis_management/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:tennis_management/features/ranking/presentation/providers/ranking_providers.dart';

class MockMatchRepository extends Mock implements MatchRepository {}

class MockRankingRepository extends Mock implements RankingRepository {}

void main() {
  test('should reload the ranking after recording a match', () async {
    final matches = MockMatchRepository();
    final rankings = MockRankingRepository();
    when(
      () =>
          matches.recordMatchResult(winnerId: 'a', loserId: 'b', score: '6-2'),
    ).thenAnswer((_) async {});
    when(
      () => rankings.getEloRankings(),
    ).thenAnswer((_) async => <UserRanking>[]);
    final container = ProviderContainer(
      overrides: [
        matchRepositoryProvider.overrideWithValue(matches),
        rankingRepositoryProvider.overrideWithValue(rankings),
      ],
    );
    addTearDown(container.dispose);
    container.listen(eloRankingProvider, (_, _) {});
    container.listen(recordMatchActionProvider, (_, _) {});
    await container.read(eloRankingProvider.future);

    await container
        .read(recordMatchActionProvider.notifier)
        .execute(winnerId: 'a', loserId: 'b', score: '6-2');
    await container.read(eloRankingProvider.future);

    verify(() => rankings.getEloRankings()).called(2);
  });
}
