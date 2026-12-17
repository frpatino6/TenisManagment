import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/core/utils/club_time.dart';
import 'package:tennis_management/features/booking/application/use_cases/book_court_use_case.dart';

void main() {
  BookCourtRequest requestStartingIn(Duration offset) {
    final start = clubNow().add(offset);
    return BookCourtRequest(
      courtId: 'court-1',
      startTime: start,
      endTime: start.add(const Duration(hours: 1)),
      price: 10,
    );
  }

  test('accepts a start later than the club wall-clock time', () {
    expect(
      requestStartingIn(const Duration(minutes: 5)).validate,
      returnsNormally,
    );
  });

  test('rejects a start earlier than the club wall-clock time', () {
    expect(
      requestStartingIn(const Duration(minutes: -5)).validate,
      throwsA(
        isA<ValidationException>().having(
          (e) => e.code,
          'code',
          'INVALID_START_TIME',
        ),
      ),
    );
  });
}
