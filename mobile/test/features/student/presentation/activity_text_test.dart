import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/student/presentation/utils/activity_text.dart';

void main() {
  test('omite la etiqueta Profesor cuando no hay nombre', () {
    expect(activityDescription('Profesor '), isEmpty);
    expect(activityDescription('Profesor - Clase'), 'Clase');
  });

  test('conserva el nombre del profesor', () {
    expect(activityDescription('Profesor Ana Ruiz'), 'Profesor Ana Ruiz');
  });
}
