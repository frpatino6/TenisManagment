import 'package:equatable/equatable.dart';

/// Resultado reportado del club que venció el plazo de confirmación del rival.
class ClubPendingMatch extends Equatable {
  final String id;
  final String winnerName;
  final String loserName;
  final String score;
  final String reportedByName;
  final DateTime reportedAt;
  final int hoursWaiting;

  const ClubPendingMatch({
    required this.id,
    required this.winnerName,
    required this.loserName,
    required this.score,
    required this.reportedByName,
    required this.reportedAt,
    required this.hoursWaiting,
  });

  factory ClubPendingMatch.fromJson(Map<String, dynamic> json) =>
      ClubPendingMatch(
        id: json['id'] as String,
        winnerName: json['winnerName'] as String,
        loserName: json['loserName'] as String,
        score: json['score'] as String,
        reportedByName: json['reportedByName'] as String,
        reportedAt: DateTime.parse(json['reportedAt'] as String),
        hoursWaiting: (json['hoursWaiting'] as num).toInt(),
      );

  @override
  List<Object?> get props => [
    id,
    winnerName,
    loserName,
    score,
    reportedByName,
    reportedAt,
    hoursWaiting,
  ];
}
