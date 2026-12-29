import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/services/http_client.dart';
import '../../../auth/domain/models/user_model.dart';
import '../../domain/models/club_pending_match.dart';
import '../../domain/models/club_player.dart';
import '../../domain/models/match_model.dart';
import '../../domain/models/pending_match.dart';
import '../../domain/repositories/match_repository.dart';

class HttpMatchRepository implements MatchRepository {
  final AppHttpClient _httpClient;
  final UserModel? _currentUser;

  final FirebaseAuth _auth;

  HttpMatchRepository(this._httpClient, this._currentUser, {FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  Future<Map<String, String>> _authHeaders() async {
    final idToken = await _auth.currentUser?.getIdToken();
    if (idToken == null) {
      throw AuthException.notAuthenticated();
    }
    return {'Authorization': 'Bearer $idToken'};
  }

  @override
  Future<void> recordMatchResult({
    required String winnerId,
    required String loserId,
    required String score,
    bool isTournament = false,
    bool isOffPeak = false,
    bool isMatchmakingChallenge = false,
  }) async {
    final currentUserId = _currentUser?.id ?? '';

    final response = await _httpClient.post(
      Uri.parse('${AppConfig.apiBaseUrl}/matches'),
      headers: await _authHeaders(),
      body: jsonEncode({
        'winnerId': winnerId == 'CURRENT_USER' ? currentUserId : winnerId,
        'loserId': loserId == 'CURRENT_USER' ? currentUserId : loserId,
        'score': score,
        'isTournament': isTournament,
        'isOffPeak': isOffPeak,
        'isMatchmakingChallenge': isMatchmakingChallenge,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception(
        'Error al registrar resultado: ${_errorOf(response.body, response.statusCode)}',
      );
    }
  }

  @override
  Future<List<ClubPlayer>> getOpponents() async =>
      (await _getList('/matches/opponents')).map(ClubPlayer.fromJson).toList();

  @override
  Future<List<PendingMatch>> getPendingMatches() async =>
      (await _getList('/matches/pending')).map(PendingMatch.fromJson).toList();

  @override
  Future<List<ClubPendingMatch>> getClubPendingMatches() async =>
      (await _getList(
        '/matches/pending?scope=club',
      )).map(ClubPendingMatch.fromJson).toList();

  @override
  Future<void> resolveMatch(String matchId, {required bool confirm}) async {
    final action = confirm ? 'confirm' : 'reject';
    final response = await _httpClient.post(
      Uri.parse('${AppConfig.apiBaseUrl}/matches/$matchId/$action'),
      headers: await _authHeaders(),
    );

    if (response.statusCode != 200) {
      throw Exception(_errorOf(response.body, response.statusCode));
    }
  }

  Future<List<Map<String, dynamic>>> _getList(String path) async {
    final response = await _httpClient.get(
      Uri.parse('${AppConfig.apiBaseUrl}$path'),
      headers: await _authHeaders(),
    );

    if (response.statusCode != 200) {
      throw Exception(_errorOf(response.body, response.statusCode));
    }
    return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  }

  String _errorOf(String body, int statusCode) {
    try {
      return (jsonDecode(body) as Map)['error'] as String? ?? '$statusCode';
    } on Object {
      return '$statusCode';
    }
  }

  @override
  Future<List<MatchModel>> getRecentMatches() async {
    // Implementaremos esto si necesitamos mostrar historial en mobile
    return [];
  }
}
