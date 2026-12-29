import 'package:equatable/equatable.dart';

class DaySummaryModel extends Equatable {
  final String date;
  final int totalBookings;
  final int confirmedBookings;
  final int pendingBookings;
  final int collected;
  final int receivable;
  final int studentCredit;

  const DaySummaryModel({
    required this.date,
    required this.totalBookings,
    required this.confirmedBookings,
    required this.pendingBookings,
    required this.collected,
    required this.receivable,
    required this.studentCredit,
  });

  factory DaySummaryModel.fromJson(Map<String, dynamic> json) {
    final bookings = json['bookings'] as Map<String, dynamic>? ?? const {};
    return DaySummaryModel(
      date: json['date']?.toString() ?? '',
      totalBookings: (bookings['total'] as num?)?.toInt() ?? 0,
      confirmedBookings: (bookings['confirmed'] as num?)?.toInt() ?? 0,
      pendingBookings: (bookings['pending'] as num?)?.toInt() ?? 0,
      collected: (json['collected'] as num?)?.toInt() ?? 0,
      receivable: (json['receivable'] as num?)?.toInt() ?? 0,
      studentCredit: (json['studentCredit'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'bookings': {
        'total': totalBookings,
        'confirmed': confirmedBookings,
        'pending': pendingBookings,
      },
      'collected': collected,
      'receivable': receivable,
      'studentCredit': studentCredit,
    };
  }

  @override
  List<Object?> get props => [
    date,
    totalBookings,
    confirmedBookings,
    pendingBookings,
    collected,
    receivable,
    studentCredit,
  ];
}
