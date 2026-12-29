import '../models/club_pending_match.dart';
import '../models/club_player.dart';
import '../models/match_model.dart';
import '../models/pending_match.dart';

/// Repositorio para la gestión de partidos.
abstract class MatchRepository {
  /// Registra el resultado de un partido.
  Future<void> recordMatchResult({
    required String winnerId,
    required String loserId,
    required String score,
    bool isTournament = false,
    bool isOffPeak = false,
    bool isMatchmakingChallenge = false,
  });

  Future<List<ClubPlayer>> getOpponents();

  Future<List<PendingMatch>> getPendingMatches();

  Future<List<ClubPendingMatch>> getClubPendingMatches();

  Future<void> resolveMatch(String matchId, {required bool confirm});

  /// Obtiene la lista de partidos recientes.
  Future<List<MatchModel>> getRecentMatches();
}
