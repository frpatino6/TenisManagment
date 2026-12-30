import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/student/presentation/widgets/booking_row.dart';

void main() {
  test('localizeServiceCodes translates the service codes inside a text', () {
    expect(
      localizeServiceCodes('individual_class, group_class, court_rental Ref 1'),
      'Clase individual, Clase grupal, Alquiler de cancha Ref 1',
    );
    expect(localizeServiceCodes('Recarga Wompi'), 'Recarga Wompi');
  });
}
