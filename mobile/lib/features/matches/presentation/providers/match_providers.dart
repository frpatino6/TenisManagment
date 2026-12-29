import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../core/services/http_client.dart';
import '../../domain/models/club_pending_match.dart';
import '../../domain/models/club_player.dart';
import '../../domain/models/pending_match.dart';
import '../../domain/repositories/match_repository.dart';
import '../../infrastructure/repositories/http_match_repository.dart';

import '../../../ranking/presentation/providers/ranking_user_provider.dart';
import '../../../ranking/presentation/providers/ranking_providers.dart';

part 'match_providers.g.dart';

@riverpod
MatchRepository matchRepository(Ref ref) {
  final httpClient = ref.watch(appHttpClientProvider);
  final currentUser = ref.watch(rankingUserProvider);
  return HttpMatchRepository(httpClient, currentUser);
}

@riverpod
Future<List<ClubPlayer>> opponents(Ref ref) =>
    ref.watch(matchRepositoryProvider).getOpponents();

@riverpod
Future<List<PendingMatch>> pendingMatches(Ref ref) =>
    ref.watch(matchRepositoryProvider).getPendingMatches();

@riverpod
Future<List<ClubPendingMatch>> clubPendingMatches(Ref ref) =>
    ref.watch(matchRepositoryProvider).getClubPendingMatches();

@riverpod
class RecordMatchAction extends _$RecordMatchAction {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<void> execute({
    required String winnerId,
    required String loserId,
    required String score,
    bool isTournament = false,
    bool isOffPeak = false,
    bool isMatchmakingChallenge = false,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(matchRepositoryProvider)
          .recordMatchResult(
            winnerId: winnerId,
            loserId: loserId,
            score: score,
            isTournament: isTournament,
            isOffPeak: isOffPeak,
            isMatchmakingChallenge: isMatchmakingChallenge,
          );
    });
    if (!state.hasError) {
      ref.invalidate(eloRankingProvider);
      ref.invalidate(raceRankingProvider);
      ref.invalidate(pendingMatchesProvider);
      ref.invalidate(clubPendingMatchesProvider);
    }
  }

  Future<void> resolve(String matchId, {required bool confirm}) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(matchRepositoryProvider)
          .resolveMatch(matchId, confirm: confirm),
    );
    ref.invalidate(eloRankingProvider);
    ref.invalidate(raceRankingProvider);
    ref.invalidate(pendingMatchesProvider);
    ref.invalidate(clubPendingMatchesProvider);
  }
}
