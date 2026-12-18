import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/court_block_model.dart';

void main() {
  group('CourtBlockModel', () {
    test('fromJson y toJson son consistentes', () {
      final model = CourtBlockModel.fromJson({
        '_id': 'b1',
        'courtId': 'c1',
        'startTime': '2030-01-01T10:00:00.000Z',
        'endTime': '2030-01-01T12:00:00.000Z',
        'reason': 'Mantenimiento',
      });
      expect(model.id, 'b1');
      expect(model.reason, 'Mantenimiento');
      expect(CourtBlockModel.fromJson(model.toJson()), model);
    });

    test('reason ausente queda vacío', () {
      final model = CourtBlockModel.fromJson({
        'id': 'b1',
        'startTime': '2030-01-01T10:00:00.000Z',
        'endTime': '2030-01-01T12:00:00.000Z',
      });
      expect(model.reason, '');
    });
  });

  group('BlockConflictModel', () {
    test('parsea bookingId, studentName y date', () {
      final model = BlockConflictModel.fromJson({
        'bookingId': 'x',
        'studentName': 'Ana Pérez',
        'date': '2030-01-01T10:00:00.000Z',
      });
      expect(model.bookingId, 'x');
      expect(model.studentName, 'Ana Pérez');
      expect(model.date, DateTime.utc(2030, 1, 1, 10));
      expect(BlockConflictModel.fromJson(model.toJson()), model);
    });

    test('studentName ausente o vacío usa Estudiante', () {
      expect(
        BlockConflictModel.fromJson({'bookingId': 'x'}).studentName,
        'Estudiante',
      );
      expect(
        BlockConflictModel.fromJson({
          'bookingId': 'x',
          'studentName': '  ',
        }).studentName,
        'Estudiante',
      );
    });

    test('date inválida queda nula', () {
      expect(BlockConflictModel.fromJson({'bookingId': 'x'}).date, isNull);
    });
  });
}
