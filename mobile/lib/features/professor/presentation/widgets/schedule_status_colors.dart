import 'package:flutter/material.dart';

/// Status colors readable as content or as fill on light and dark glass.
class ScheduleStatusColors {
  final Color available;
  final Color blocked;
  final Color booked;
  final Color error;
  final Color neutral;

  const ScheduleStatusColors._({
    required this.available,
    required this.blocked,
    required this.booked,
    required this.error,
    required this.neutral,
  });

  static const double tintAlpha = 0.28;
  static const double fillAlpha = 0.8;
  static const double freeTextAlpha = 0.85;

  static const _light = ScheduleStatusColors._(
    available: Color(0xFF1B5E20),
    blocked: Color(0xFF8A3B00),
    booked: Color(0xFF0D47A1),
    error: Color(0xFF9B0014),
    neutral: Color(0xFF37474F),
  );

  static const _dark = ScheduleStatusColors._(
    available: Color(0xFFA5D6A7),
    blocked: Color(0xFFFFCC80),
    booked: Color(0xFF90CAF9),
    error: Color(0xFFFFB4AB),
    neutral: Color(0xFFCFD8DC),
  );

  static ScheduleStatusColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? _dark : _light;
  }
}
