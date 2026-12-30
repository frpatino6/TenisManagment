import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_booking_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_court_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_professor_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_student_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_debt_report_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_payment_model.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_bookings_list_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_courts_list_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_debt_report_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_payments_list_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_professors_list_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_students_list_screen.dart';

import '../../../../helpers/large_text.dart';

const _name = 'Maximiliano Rodríguez Fernández';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  final booking = TenantBookingModel(
    id: 'b1',
    serviceType: 'individual_class',
    status: 'pending',
    paymentStatus: 'pending',
    price: 1234567890,
    date: DateTime(2024, 3, 5),
    startTime: DateTime(2024, 3, 5, 10),
    endTime: DateTime(2024, 3, 5, 11),
    student: StudentInfo(id: 's1', name: _name, email: 'max@test.com'),
    createdAt: DateTime(2024),
    updatedAt: DateTime(2024),
  );

  final payments = TenantPaymentsResponse(
    payments: [
      TenantPaymentModel(
        id: 'p1',
        reference: 'TRX-1',
        amount: 1234567890,
        currency: 'COP',
        status: 'PENDING',
        gateway: 'WOMPI',
        date: DateTime(2024, 3, 5),
        studentName: _name,
        type: 'manual',
        description: 'Clase individual en la cancha principal',
      ),
    ],
    pagination: PaymentsPagination(
      page: 1,
      limit: 20,
      total: 40,
      totalPages: 2,
    ),
    totalAmount: 1234567890,
  );

  final debts = TenantDebtReportModel(
    summary: DebtSummary(
      totalDebt: 1234567890,
      debtByBalance: 1234567890,
      debtByPendingPayments: 1234567890,
      debtorCount: 1,
    ),
    debtors: [
      DebtorItem(
        studentId: 's1',
        name: _name,
        email: 'maximiliano.rodriguez.fernandez@test.com',
        phone: '',
        balance: -1234567890,
        pendingPaymentsAmount: 1234567890,
        totalDebt: 1234567890,
      ),
    ],
  );

  final student = TenantStudentModel(
    id: 's1',
    name: _name,
    email: 'maximiliano.rodriguez.fernandez@test.com',
    membershipType: 'basic',
    balance: -1234567890,
    isActive: true,
    joinedAt: DateTime(2024),
  );

  const professor = TenantProfessorModel(
    id: 'p1',
    name: _name,
    email: 'maximiliano.rodriguez.fernandez@test.com',
    phone: '3000000000',
    specialties: ['Tenis'],
    hourlyRate: 50000,
    experienceYears: 3,
    isActive: true,
    bookingsCount: 2,
  );

  const court = TenantCourtModel(
    id: 'c1',
    name: 'Cancha principal de arcilla',
    type: 'tennis',
    price: 1234567890,
    isActive: true,
    description: 'Cancha cubierta con iluminación nocturna',
    features: ['Iluminación', 'Techada'],
  );

  Future<void> pump(WidgetTester tester, Widget screen, Brightness b) async {
    useSmallPhone(tester);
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
                total: 40,
                totalPages: 2,
              ),
            },
          ),
          tenantPaymentsProvider.overrideWithValue(AsyncValue.data(payments)),
          debtReportProvider.overrideWith((ref) async => debts),
          tenantStudentsProvider.overrideWith(
            (ref) async => TenantStudentsResponse(
              students: [student],
              pagination: StudentPagination(
                total: 1,
                page: 1,
                limit: 10,
                pages: 1,
              ),
            ),
          ),
          tenantProfessorsProvider.overrideWith((ref) async => [professor]),
          tenantCourtsProvider.overrideWith((ref) async => [court]),
        ],
        child: largeTextApp(screen, b),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> reveal(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );

  for (final brightness in Brightness.values) {
    testWidgets('bookings row keeps the payment action (${brightness.name})', (
      tester,
    ) async {
      await pump(tester, const TenantBookingsListScreen(), brightness);
      await reveal(tester, find.text('Confirmar Pago'));
      await tester.ensureVisible(find.text('Confirmar Pago'));
      await tester.pumpAndSettle();

      expect(find.byType(GlassListRow), findsOneWidget);
      expect(find.text('PENDIENTE'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Confirmar Pago'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('payments row keeps the collection (${brightness.name})', (
      tester,
    ) async {
      await pump(tester, const TenantPaymentsListScreen(), brightness);
      await reveal(tester, find.text('Confirmar Cobro'));
      await tester.ensureVisible(find.text('Confirmar Cobro'));
      await tester.pumpAndSettle();

      expect(find.text('PAGO MANUAL'), findsOneWidget);
      expect(find.text('Ref: TRX-1'), findsOneWidget);
      expect(find.text('Siguiente'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Confirmar Cobro'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('debt report shows debtor row (${brightness.name})', (
      tester,
    ) async {
      await pump(tester, const TenantDebtReportScreen(), brightness);
      await reveal(tester, find.text('Pendientes'));

      expect(find.byType(GlassListRow), findsOneWidget);
      expect(find.text(_name), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('students row shows balance (${brightness.name})', (
      tester,
    ) async {
      await pump(tester, const TenantStudentsListScreen(), brightness);
      await reveal(tester, find.textContaining('Balance:'));

      expect(find.byType(GlassListRow), findsOneWidget);
      expect(find.text(_name), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('professors row keeps deactivation (${brightness.name})', (
      tester,
    ) async {
      await pump(tester, const TenantProfessorsListScreen(), brightness);
      await reveal(tester, find.text('Desactivar'));
      await tester.ensureVisible(find.text('Desactivar'));
      await tester.pumpAndSettle();

      expect(find.byType(GlassListRow), findsOneWidget);
      expect(find.text('Activo'), findsOneWidget);
      expect(find.text('2 Reservas'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tapAt(
        tester.getCenter(find.text('Desactivar')) - const Offset(0, 1),
      );
      await tester.pumpAndSettle();
      expect(find.text('Desactivar Profesor'), findsOneWidget);
    });

    testWidgets('courts row keeps every menu action (${brightness.name})', (
      tester,
    ) async {
      await pump(tester, const TenantCourtsListScreen(), brightness);
      await reveal(tester, find.text('Activa'));
      expect(find.byType(GlassListRow), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      for (final action in ['Editar', 'Bloqueos', 'Desactivar', 'Eliminar']) {
        expect(find.text(action), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  Future<void> pumpWithInset(WidgetTester tester, Widget screen) async {
    await pump(tester, screen, Brightness.light);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    await tester.pumpAndSettle();
  }

  final footers = <String, (Widget, Finder)>{
    'pagos': (const TenantPaymentsListScreen(), find.text('Siguiente')),
    'estudiantes': (
      const TenantStudentsListScreen(),
      find.byIcon(Icons.chevron_right).last,
    ),
    'reservas': (
      const TenantBookingsListScreen(),
      find.byIcon(Icons.chevron_right).last,
    ),
  };

  for (final entry in footers.entries) {
    testWidgets('paginación de ${entry.key} sobre la barra de gestos', (
      tester,
    ) async {
      await pumpWithInset(tester, entry.value.$1);

      expect(
        tester.getBottomLeft(entry.value.$2).dy,
        lessThanOrEqualTo(800 - 48),
      );
    });
  }

  testWidgets('reservas muestra la página solo en los controles', (
    tester,
  ) async {
    await pump(tester, const TenantBookingsListScreen(), Brightness.light);
    await tester.pumpAndSettle();

    expect(find.textContaining('Página'), findsOneWidget);
    expect(find.text('Página 1 de 2'), findsOneWidget);
  });
}
