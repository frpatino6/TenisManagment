import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/court_calendar_model.dart';

void main() {
  test('fromJson parsea canchas, reservas y bloqueos', () {
    final model = CourtCalendarModel.fromJson({
      'date': '2030-01-01',
      'courts': [
        {
          'id': 'c1',
          'name': 'Cancha 1',
          'isActive': false,
          'reservations': [
            {
              'id': 'r1',
              'startTime': '2030-01-01T10:00:00.000Z',
              'endTime': '2030-01-01T11:00:00.000Z',
              'status': 'confirmed',
              'studentName': 'Ana',
              'type': 'court_rental',
            },
          ],
          'blocks': [
            {
              'id': 'b1',
              'startTime': '2030-01-01T12:00:00.000Z',
              'endTime': '2030-01-01T14:00:00.000Z',
              'reason': 'Lluvia',
            },
          ],
        },
      ],
    });
    expect(model.date, '2030-01-01');
    final court = model.courts.single;
    expect(court.isActive, isFalse);
    expect(court.reservations.single.studentName, 'Ana');
    expect(court.reservations.single.startTime, DateTime.utc(2030, 1, 1, 10));
    expect(court.blocks.single.reason, 'Lluvia');
  });

  test('listas ausentes quedan vacías', () {
    final model = CourtCalendarModel.fromJson({'date': 'd'});
    expect(model.courts, isEmpty);
    final court = CalendarCourtModel.fromJson({'id': 'c', 'name': 'n'});
    expect(court.reservations, isEmpty);
    expect(court.blocks, isEmpty);
    expect(court.isActive, isTrue);
  });
}
