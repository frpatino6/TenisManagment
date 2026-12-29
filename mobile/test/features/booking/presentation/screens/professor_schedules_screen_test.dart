import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/booking/domain/models/schedule_model.dart';
import 'package:tennis_management/features/booking/presentation/providers/professor_schedules_provider.dart';
import 'package:tennis_management/features/booking/presentation/screens/professor_schedules_screen.dart';

void main() {
  testWidgets('ProfessorSchedulesScreen uses the frosted scaffold', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          currentTenantSuspendedProvider.overrideWith((ref) => false),
          professorSchedulesDataProvider.overrideWith(
            (ref, professorId) async => ProfessorSchedulesResponse(
              professorId: professorId,
              professorName: 'Profesor',
              schedules: [],
            ),
          ),
        ],
        child: const MaterialApp(
          home: ProfessorSchedulesScreen(
            professorId: 'prof-1',
            professorName: 'Profesor',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FrostedScaffold), findsOneWidget);
    expect(find.text('No hay horarios disponibles'), findsOneWidget);
  });
}
