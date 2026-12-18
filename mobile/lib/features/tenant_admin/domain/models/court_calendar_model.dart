import 'package:equatable/equatable.dart';

class CalendarReservationModel extends Equatable {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final String status;
  final String studentName;
  final String type;

  const CalendarReservationModel({
    required this.id,
    required this.startTime,
    required this.endTime,
    this.status = '',
    this.studentName = '',
    this.type = '',
  });

  factory CalendarReservationModel.fromJson(Map<String, dynamic> json) {
    return CalendarReservationModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      status: json['status']?.toString() ?? '',
      studentName: json['studentName']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
    );
  }

  @override
  List<Object?> get props => [
    id,
    startTime,
    endTime,
    status,
    studentName,
    type,
  ];
}

class CalendarBlockModel extends Equatable {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final String reason;

  const CalendarBlockModel({
    required this.id,
    required this.startTime,
    required this.endTime,
    this.reason = '',
  });

  factory CalendarBlockModel.fromJson(Map<String, dynamic> json) {
    return CalendarBlockModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      reason: json['reason']?.toString() ?? '',
    );
  }

  @override
  List<Object?> get props => [id, startTime, endTime, reason];
}

class CalendarCourtModel extends Equatable {
  final String id;
  final String name;
  final bool isActive;
  final List<CalendarReservationModel> reservations;
  final List<CalendarBlockModel> blocks;

  const CalendarCourtModel({
    required this.id,
    required this.name,
    this.isActive = true,
    this.reservations = const [],
    this.blocks = const [],
  });

  factory CalendarCourtModel.fromJson(Map<String, dynamic> json) {
    List<T> parse<T>(dynamic raw, T Function(Map<String, dynamic>) builder) {
      if (raw is! List) return <T>[];
      return raw.whereType<Map<String, dynamic>>().map(builder).toList();
    }

    return CalendarCourtModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isActive: json['isActive'] as bool? ?? true,
      reservations: parse(
        json['reservations'],
        CalendarReservationModel.fromJson,
      ),
      blocks: parse(json['blocks'], CalendarBlockModel.fromJson),
    );
  }

  @override
  List<Object?> get props => [id, name, isActive, reservations, blocks];
}

class CourtCalendarModel extends Equatable {
  final String date;
  final List<CalendarCourtModel> courts;

  const CourtCalendarModel({required this.date, this.courts = const []});

  factory CourtCalendarModel.fromJson(Map<String, dynamic> json) {
    final raw = json['courts'];
    return CourtCalendarModel(
      date: json['date']?.toString() ?? '',
      courts: raw is List
          ? raw
                .whereType<Map<String, dynamic>>()
                .map(CalendarCourtModel.fromJson)
                .toList()
          : const [],
    );
  }

  @override
  List<Object?> get props => [date, courts];
}
