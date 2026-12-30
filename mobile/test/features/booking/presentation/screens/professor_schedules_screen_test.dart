import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/booking/domain/models/schedule_model.dart';
import 'package:tennis_management/features/booking/presentation/providers/professor_schedules_provider.dart';
import 'package:tennis_management/features/booking/presentation/screens/professor_schedules_screen.dart';

import '../../../../helpers/large_text.dart';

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

  for (final brightness in Brightness.values) {
    testWidgets('should group slots at 360px x2 in ${brightness.name}', (
      tester,
    ) async {
      useSmallPhone(tester);
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, now.day + 1);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
            currentTenantSuspendedProvider.overrideWith((ref) => false),
            professorSchedulesDataProvider.overrideWith(
              (ref, professorId) async => ProfessorSchedulesResponse(
                professorId: professorId,
                professorName: 'Profesor',
                schedules: [
                  TenantSchedulesGroup(
                    tenantId: 't',
                    tenantName: 'Club de Tenis Los Álamos del Norte',
                    tenantSlug: 'alamos',
                    schedules: [
                      ScheduleModel(
                        id: 's',
                        date: day.toIso8601String(),
                        startTime: day.add(const Duration(hours: 9)),
                        endTime: day.add(const Duration(hours: 10)),
                        status: 'pending',
                        isAvailable: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          child: largeTextApp(
            const ProfessorSchedulesScreen(
              professorId: 'prof-1',
              professorName: 'Profesor',
            ),
            brightness,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GlassListPanel), findsOneWidget);
      expect(find.text('Club de Tenis Los Álamos del Norte'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, '09:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
