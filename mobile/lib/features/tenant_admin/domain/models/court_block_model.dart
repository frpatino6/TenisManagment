import 'package:equatable/equatable.dart';

class CourtBlockModel extends Equatable {
  final String id;
  final String courtId;
  final DateTime startTime;
  final DateTime endTime;
  final String reason;

  const CourtBlockModel({
    required this.id,
    required this.courtId,
    required this.startTime,
    required this.endTime,
    this.reason = '',
  });

  factory CourtBlockModel.fromJson(Map<String, dynamic> json) {
    return CourtBlockModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      courtId: json['courtId']?.toString() ?? '',
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      reason: json['reason']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'courtId': courtId,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'reason': reason,
    };
  }

  @override
  List<Object?> get props => [id, courtId, startTime, endTime, reason];
}

class BlockConflictModel extends Equatable {
  static const defaultStudentName = 'Estudiante';

  final String bookingId;
  final String studentName;
  final DateTime? date;

  const BlockConflictModel({
    required this.bookingId,
    this.studentName = defaultStudentName,
    this.date,
  });

  factory BlockConflictModel.fromJson(Map<String, dynamic> json) {
    final name = json['studentName']?.toString().trim() ?? '';
    return BlockConflictModel(
      bookingId: json['bookingId']?.toString() ?? '',
      studentName: name.isEmpty ? defaultStudentName : name,
      date: DateTime.tryParse(json['date']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bookingId': bookingId,
      'studentName': studentName,
      'date': date?.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [bookingId, studentName, date];
}
