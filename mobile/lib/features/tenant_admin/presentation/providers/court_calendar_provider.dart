import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/http_client.dart';
import '../../../../core/utils/club_time.dart';
import '../../domain/models/court_calendar_model.dart';
import '../../domain/repositories/court_calendar_repository.dart';
import '../../infrastructure/repositories/court_calendar_repository_impl.dart';

final courtCalendarRepositoryProvider = Provider<CourtCalendarRepository>((
  ref,
) {
  final httpClient = ref.watch(appHttpClientProvider);
  return CourtCalendarRepositoryImpl(httpClient: httpClient);
});

class CourtCalendarDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = clubNow();
    return DateTime.utc(now.year, now.month, now.day);
  }

  void select(DateTime date) {
    state = DateTime.utc(date.year, date.month, date.day);
  }

  void shift(int days) {
    state = state.add(Duration(days: days));
  }
}

final courtCalendarDateProvider =
    NotifierProvider.autoDispose<CourtCalendarDateNotifier, DateTime>(
      CourtCalendarDateNotifier.new,
    );

String formatCalendarDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

final courtCalendarProvider = FutureProvider.autoDispose<CourtCalendarModel>((
  ref,
) {
  final date = ref.watch(courtCalendarDateProvider);
  return ref
      .watch(courtCalendarRepositoryProvider)
      .getCalendar(formatCalendarDate(date));
});
