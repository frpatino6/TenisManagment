import 'package:equatable/equatable.dart';

class ClubPlayer extends Equatable {
  final String userId;
  final String name;

  const ClubPlayer({required this.userId, required this.name});

  factory ClubPlayer.fromJson(Map<String, dynamic> json) => ClubPlayer(
    userId: json['userId'] as String,
    name: json['name'] as String,
  );

  @override
  List<Object?> get props => [userId, name];
}
