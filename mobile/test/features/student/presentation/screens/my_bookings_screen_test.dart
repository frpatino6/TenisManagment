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

BookingModel rental({CourtBookingModel? court}) => BookingModel.fromJson({
  'id': 'booking-1',
  'serviceType': 'court_rental',
  'status': 'confirmed',
  'price': 20000,
  'professor': {'id': '', 'name': ''},
  'court': court?.toJson(),
});

Future<void> pumpScreen(WidgetTester tester, BookingModel booking) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
        currentTenantProvider.overrideWith((ref) async => null),
        upcomingBookingsProvider.overrideWith((ref, filter) async => [booking]),
      ],
      child: const MaterialApp(home: MyBookingsScreen()),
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
}
