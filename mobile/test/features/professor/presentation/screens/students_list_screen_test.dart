import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/professor/domain/models/student_model.dart';
import 'package:tennis_management/features/professor/presentation/providers/students_provider.dart';
import 'package:tennis_management/features/professor/presentation/screens/students_list_screen.dart';

import '../../../../helpers/large_text.dart';

void main() {
  final student = StudentModel(
    id: 's',
    name: 'Valentina Rodríguez Montealegre',
    email: 'valentina.rodriguez.montealegre@example.com',
    phone: '3000000000',
    membershipType: MembershipType.premium,
    balance: 0,
  );

  for (final brightness in Brightness.values) {
    testWidgets('should list students at 360px x2 in ${brightness.name}', (
      tester,
    ) async {
      useSmallPhone(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            frostedPaletteProvider.overrideWithValue(FrostedPalette.professor),
            studentsListProvider.overrideWith((ref) async => [student]),
          ],
          child: largeTextApp(const StudentsListScreen(), brightness),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GlassListRow), findsOneWidget);
      expect(find.text(student.name), findsOneWidget);
      expect(find.text(student.email), findsOneWidget);
      expect(find.text(student.phone!), findsOneWidget);
      expect(find.text(student.membershipTypeDisplayName), findsOneWidget);
      expect(find.text('Estudiantes'), findsOneWidget);
      expect(find.text('1 estudiante'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
