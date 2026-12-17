import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/utils/club_time.dart';

void main() {
  test('keeps the local wall-clock components labelled as UTC', () {
    final result = clubNow(DateTime(2026, 3, 15, 23, 45, 30, 1, 2));

    expect(result, DateTime.utc(2026, 3, 15, 23, 45, 30, 1, 2));
    expect(result.isUtc, isTrue);
  });

  test('defaults to the current wall-clock time', () {
    final before = DateTime.now();
    final result = clubNow();
    final after = DateTime.now();

    expect(result.isBefore(clubNow(before)), isFalse);
    expect(result.isAfter(clubNow(after)), isFalse);
  });
}
