import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_booking_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_debt_report_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_student_model.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_booking_calendar_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_booking_creation_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_bookings_list_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_debt_report_screen.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  final booking = TenantBookingModel(
    id: 'b1',
    serviceType: 'court_rental',
    status: 'pending',
    paymentStatus: 'pending',
    price: 50000,
    date: DateTime(2026, 1, 5),
    startTime: DateTime(2026, 1, 5, 10),
    endTime: DateTime(2026, 1, 5, 11),
    student: StudentInfo(id: 's1', name: 'John Doe', email: 'john@test.com'),
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  for (final brightness in Brightness.values) {
    Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
      tester.view.physicalSize = const Size(411, 891);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
            tenantBookingsProvider.overrideWith(
              (ref) async => {
                'bookings': [booking],
                'pagination': BookingPagination(
                  page: 1,
                  limit: 20,
                  total: 1,
                  totalPages: 1,
                ),
              },
            ),
            bookingCalendarProvider.overrideWith((ref, range) async => {}),
            tenantStudentsProvider.overrideWith(
              (ref) => Completer<TenantStudentsResponse>().future,
            ),
            debtReportProvider.overrideWith(
              (ref) async => TenantDebtReportModel(
                summary: DebtSummary(
                  totalDebt: 0,
                  debtByBalance: 0,
                  debtByPendingPayments: 0,
                  debtorCount: 0,
                ),
                debtors: const [],
              ),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: screen,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('bookings list renders on glass (${brightness.name})', (
      tester,
    ) async {
      await pumpScreen(tester, const TenantBookingsListScreen());

      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('Confirmar Pago'), findsOneWidget);
      expect(find.text('Mostrando 1 de 1 reservas'), findsOneWidget);
    });

    testWidgets('booking calendar shows empty day (${brightness.name})', (
      tester,
    ) async {
      await pumpScreen(tester, const TenantBookingCalendarScreen());

      expect(find.text('2 semanas'), findsOneWidget);
      expect(find.text('2 weeks'), findsNothing);
      expect(find.textContaining('Sun'), findsNothing);
      expect(find.text('dom'), findsOneWidget);

      expect(find.text('No hay reservas para este día'), findsOneWidget);
    });

    testWidgets('booking creation renders form (${brightness.name})', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        TenantBookingCreationScreen(
          courtId: 'c1',
          courtName: 'Cancha 1',
          courtPrice: 50000,
          date: DateTime(2026, 1, 5),
          startTime: DateTime(2026, 1, 5, 10),
        ),
      );

      expect(find.text('Seleccionar Jugador'), findsOneWidget);
      expect(find.text('Confirmar Reserva'), findsOneWidget);
    });

    testWidgets('debt report shows empty state (${brightness.name})', (
      tester,
    ) async {
      await pumpScreen(tester, const TenantDebtReportScreen());

      expect(find.text('¡No hay deudas pendientes!'), findsOneWidget);
    });
  }
}
