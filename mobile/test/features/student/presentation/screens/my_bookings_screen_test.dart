import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/student/domain/models/booking_model.dart';
import 'package:tennis_management/features/student/presentation/providers/student_provider.dart';
import 'package:tennis_management/features/student/presentation/screens/my_bookings_screen.dart';
import 'package:tennis_management/features/student/presentation/widgets/booking_row.dart';
import 'package:tennis_management/features/student/presentation/widgets/cancel_booking_dialog.dart';

import '../../../../helpers/large_text.dart';

BookingModel rental({CourtBookingModel? court}) => BookingModel.fromJson({
  'id': 'booking-1',
  'serviceType': 'court_rental',
  'status': 'confirmed',
  'price': 20000,
  'professor': {'id': '', 'name': ''},
  'court': court?.toJson(),
});

BookingModel lesson({String status = 'confirmed', required DateTime start}) =>
    BookingModel.fromJson({
      'id': 'booking-2',
      'serviceType': 'individual_class',
      'status': status,
      'price': 85000,
      'professor': {
        'id': 'prof-1',
        'name': 'Maximiliano Rodríguez Fernández',
        'email': 'prof@test.com',
        'specialties': <String>[],
        'pricing': {'individualClass': 0, 'groupClass': 0, 'courtRental': 0},
      },
      'schedule': {
        'id': 'schedule-1',
        'professorId': 'prof-1',
        'startTime': start.toIso8601String(),
        'endTime': start.add(const Duration(hours: 1)).toIso8601String(),
        'type': 'individual_class',
        'price': 85000,
        'status': 'confirmed',
      },
      'court': {
        'id': 'court-1',
        'name': 'Cancha 1',
        'type': 'tennis',
        'price': 0,
      },
    });

DateTime todayAt(int hour) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour);
}

Future<void> pumpScreen(
  WidgetTester tester,
  BookingModel booking, {
  List<BookingModel> history = const [],
  bool suspended = false,
  Brightness? largeTextBrightness,
}) async {
  const screen = MyBookingsScreen();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
        currentTenantProvider.overrideWith((ref) async => null),
        currentTenantSuspendedProvider.overrideWithValue(suspended),
        upcomingBookingsProvider.overrideWith((ref, filter) async => [booking]),
        bookingHistoryProvider.overrideWith((ref, filter) async => history),
      ],
      child: largeTextBrightness == null
          ? const MaterialApp(home: screen)
          : largeTextApp(screen, largeTextBrightness),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting());

  testWidgets('court rental is titled with the court name', (tester) async {
    await pumpScreen(
      tester,
      rental(
        court: CourtBookingModel(
          id: 'court-1',
          name: 'Cancha Central',
          type: 'tennis',
          price: 20000,
        ),
      ),
    );

    expect(find.text('Cancha Central'), findsOneWidget);
  });

  testWidgets('court rental without court is titled Cancha', (tester) async {
    await pumpScreen(tester, rental());

    expect(find.text('Cancha'), findsOneWidget);
  });

  testWidgets('shows date, time, service and price of a booking', (
    tester,
  ) async {
    await pumpScreen(tester, lesson(start: todayAt(10)));

    expect(find.text('Hoy'), findsOneWidget);
    expect(find.textContaining('10:00 - 11:00'), findsOneWidget);
    expect(find.text('Clase individual · Cancha 1'), findsOneWidget);
    expect(find.text('Confirmado'), findsNothing);
    expect(find.text('Detalles'), findsNothing);
    expect(find.text('1 reserva'), findsOneWidget);
  });

  testWidgets('shows the status of a pending booking', (tester) async {
    await pumpScreen(tester, lesson(status: 'pending', start: todayAt(10)));

    expect(find.text('Pendiente'), findsOneWidget);
  });

  testWidgets('cancelled bookings only appear in the history tab', (
    tester,
  ) async {
    await pumpScreen(tester, lesson(status: 'cancelled', start: todayAt(10)));

    expect(find.textContaining('10:00 - 11:00'), findsNothing);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.textContaining('10:00 - 11:00'), findsOneWidget);
    expect(find.text('Cancelado'), findsOneWidget);
  });

  testWidgets('tapping a booking opens its detail', (tester) async {
    await pumpScreen(tester, lesson(start: todayAt(10)));

    await tester.tap(find.textContaining('10:00 - 11:00'));
    await tester.pumpAndSettle();

    expect(find.text('Detalles de la Reserva'), findsOneWidget);
  });

  testWidgets('cancel opens the cancellation dialog', (tester) async {
    await pumpScreen(tester, lesson(start: todayAt(10)));

    final cancel = find.widgetWithText(TextButton, 'Cancelar');
    expect(tester.getSize(cancel).height, greaterThanOrEqualTo(48));
    await tester.tap(cancel);
    await tester.pump();

    expect(find.byType(CancelBookingDialog), findsOneWidget);
  });

  testWidgets('a suspended club hides cancel', (tester) async {
    await pumpScreen(tester, lesson(start: todayAt(10)), suspended: true);

    expect(find.byType(BookingRow), findsOneWidget);
    expect(find.text('Cancelar'), findsNothing);
  });

  testWidgets('history shows the status and no cancel', (tester) async {
    await pumpScreen(
      tester,
      lesson(start: todayAt(10)),
      history: [lesson(status: 'completed', start: DateTime(2020, 3, 5, 9))],
    );
    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('Completado'), findsOneWidget);
    expect(find.text('2020'), findsOneWidget);
    expect(find.text('Cancelar'), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits a small phone with large text in ${brightness.name}', (
      tester,
    ) async {
      useSmallPhone(tester);
      await pumpScreen(
        tester,
        lesson(status: 'pending', start: todayAt(10)),
        history: [lesson(status: 'cancelled', start: DateTime(2020, 3, 5, 9))],
        largeTextBrightness: brightness,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Historial'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
