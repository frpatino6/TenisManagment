import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tenant_admin/presentation/utils/tenant_labels.dart';

void main() {
  test('translates membership types and keeps unknown ones', () {
    expect(membershipLabel('basic'), 'Básico');
    expect(membershipLabel('premium'), 'Premium');
    expect(membershipLabel('gold'), 'gold');
  });

  test('replaces known identifiers inside stored texts', () {
    expect(
      localizeStoredText('Reserva de individual_class'),
      'Reserva de Clase Individual',
    );
    expect(
      localizeStoredText('Estado: CANCELLED. group_class - court_rental'),
      'Estado: Cancelada. Clase Grupal - Alquiler de Cancha',
    );
    expect(localizeStoredText('Ref: ABCPENDING1'), 'Ref: ABCPENDING1');
  });
}
