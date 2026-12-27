import 'package:equatable/equatable.dart';

/// Resultado reportado que todavía espera la confirmación del rival.
class PendingMatch extends Equatable {
  final String id;
  final String opponentName;
  final bool iWon;
  final String score;
  final bool canConfirm;

  const PendingMatch({
    required this.id,
    required this.opponentName,
    required this.iWon,
    required this.score,
    required this.canConfirm,
  });

  factory PendingMatch.fromJson(Map<String, dynamic> json) => PendingMatch(
    id: json['id'] as String,
    opponentName: json['opponentName'] as String,
    iWon: json['iWon'] as bool,
    score: json['score'] as String,
    canConfirm: json['canConfirm'] as bool,
  );

  @override
  List<Object?> get props => [id, opponentName, iWon, score, canConfirm];
}
