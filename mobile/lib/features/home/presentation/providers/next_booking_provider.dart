import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/club_time.dart';
import '../../../student/domain/models/booking_model.dart';
import '../../../student/presentation/providers/student_provider.dart';

/// Nearest future booking that is neither cancelled nor completed.
final nextBookingProvider = Provider.autoDispose<AsyncValue<BookingModel?>>((
  ref,
) {
  return ref.watch(studentBookingsProvider).whenData((bookings) {
    final now = clubNow();
    BookingModel? next;
    DateTime? nextStart;

    for (final booking in bookings) {
      if (booking.status == 'cancelled' || booking.status == 'completed') {
        continue;
      }
      final start = DateTime.tryParse(booking.schedule.startTime);
      if (start == null || !start.isAfter(now)) continue;
      if (nextStart == null || start.isBefore(nextStart)) {
        next = booking;
        nextStart = start;
      }
    }

    return next;
  });
});
