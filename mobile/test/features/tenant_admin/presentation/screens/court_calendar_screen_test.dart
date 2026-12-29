import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/court_calendar_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/court_calendar_repository.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/court_calendar_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/court_calendar_screen.dart';

class _Repo implements CourtCalendarRepository {
  final CourtCalendarModel model;

  _Repo(this.model);

  @override
  Future<CourtCalendarModel> getCalendar(String date) async => model;
}

Widget _app(CourtCalendarModel model) {
  return ProviderScope(
    overrides: [
      frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
      courtCalendarRepositoryProvider.overrideWithValue(_Repo(model)),
    ],
    child: const MaterialApp(home: CourtCalendarScreen()),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets('muestra una columna por cancha con reservas y bloqueos', (
    tester,
  ) async {
    final model = CourtCalendarModel(
      date: '2030-01-01',
      courts: [
        CalendarCourtModel(
          id: 'c1',
          name: 'Cancha 1',
          reservations: [
            CalendarReservationModel(
              id: 'r1',
              startTime: DateTime.utc(2030, 1, 1, 10),
              endTime: DateTime.utc(2030, 1, 1, 11),
              studentName: 'Ana',
            ),
          ],
        ),
        CalendarCourtModel(
          id: 'c2',
          name: 'Cancha 2',
          blocks: [
            CalendarBlockModel(
              id: 'b1',
              startTime: DateTime.utc(2030, 1, 1, 12),
              endTime: DateTime.utc(2030, 1, 1, 14),
              reason: 'Lluvia',
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(_app(model));
    expect(find.text('Cargando calendario...'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Cancha 1'), findsOneWidget);
    expect(find.text('Cancha 2'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Lluvia'), findsOneWidget);
    expect(find.byKey(const ValueKey('reservation-r1')), findsOneWidget);
    expect(find.byKey(const ValueKey('block-b1')), findsOneWidget);
  });

  testWidgets('un bloque muy corto no desborda', (tester) async {
    final model = CourtCalendarModel(
      date: '2030-01-01',
      courts: [
        CalendarCourtModel(
          id: 'c1',
          name: 'Cancha 1',
          blocks: [
            CalendarBlockModel(
              id: 'b1',
              startTime: DateTime.utc(2030, 1, 1, 10),
              endTime: DateTime.utc(2030, 1, 1, 10, 15),
              reason: 'Mantenimiento',
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(_app(model));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('block-b1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('muestra estado vacío sin canchas', (tester) async {
    await tester.pumpWidget(_app(const CourtCalendarModel(date: '2030-01-01')));
    await tester.pumpAndSettle();
    expect(find.text('No hay canchas para mostrar'), findsOneWidget);
  });
}
