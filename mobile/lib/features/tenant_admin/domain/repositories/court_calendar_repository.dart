import '../models/court_calendar_model.dart';

abstract class CourtCalendarRepository {
  Future<CourtCalendarModel> getCalendar(String date);
}
