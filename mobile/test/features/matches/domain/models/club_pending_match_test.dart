import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/matches/domain/models/club_pending_match.dart';

void main() {
  test('should parse a club pending match from json', () {
    final match = ClubPendingMatch.fromJson(const {
      'id': 'm1',
      'winnerName': 'Ana',
      'loserName': 'Beto',
      'score': '6-4 6-3',
      'reportedByName': 'Ana',
      'reportedAt': '2026-12-26T10:00:00.000Z',
      'hoursWaiting': 50,
    });

    expect(match.id, 'm1');
    expect(match.winnerName, 'Ana');
    expect(match.loserName, 'Beto');
    expect(match.score, '6-4 6-3');
    expect(match.reportedByName, 'Ana');
    expect(match.reportedAt, DateTime.utc(2026, 12, 26, 10));
    expect(match.hoursWaiting, 50);
  });
}
