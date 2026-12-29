import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/features/student/domain/models/booking_model.dart';
import 'package:tennis_management/features/student/domain/models/cancellation_models.dart';
import 'package:tennis_management/features/student/domain/repositories/student_repository.dart';
import 'package:tennis_management/features/student/presentation/providers/student_provider.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/features/student/presentation/widgets/cancel_booking_dialog.dart';
import 'package:tennis_management/features/tenant/domain/models/tenant_model.dart';

class MockStudentRepository extends Mock implements StudentRepository {}

BookingModel buildBooking({
  String serviceType = 'individual_class',
  CourtBookingModel? court,
}) {
  final now = DateTime.now().toIso8601String();
  return BookingModel(
    id: 'booking-1',
    professor: ProfessorBookingModel(
      id: 'prof-1',
      name: 'Ana Gómez',
      email: 'ana@test.com',
      specialties: const [],
      pricing: PricingConfig(individualClass: 0, groupClass: 0, courtRental: 0),
    ),
    schedule: AvailableScheduleModel(
      id: 'schedule-1',
      professorId: 'prof-1',
      startTime: now,
      endTime: now,
    ),
    court: court,
    serviceType: serviceType,
    price: 50000,
    status: 'confirmed',
    createdAt: now,
  );
}

const refundPreview = CancellationPreviewModel(
  allowed: true,
  withinWindow: true,
  windowHours: 24,
  paidAmount: 50000,
  refundAmount: 50000,
);

void main() {
  late MockStudentRepository repository;
  CancellationResultModel? dialogResult;

  setUp(() {
    repository = MockStudentRepository();
    dialogResult = null;
  });

  Future<void> openDialog(
    WidgetTester tester,
    BookingModel booking, {
    TenantModel? tenant,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          studentRepositoryProvider.overrideWithValue(repository),
          if (tenant != null)
            currentTenantProvider.overrideWith((ref) async => tenant),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  dialogResult = await showDialog<CancellationResultModel>(
                    context: context,
                    builder: (_) => CancelBookingDialog(booking: booking),
                  );
                },
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  void stubPreview(CancellationPreviewModel preview) {
    when(
      () => repository.getCancellationPreview('booking-1'),
    ).thenAnswer((_) async => preview);
  }

  Finder confirmButton() => find.widgetWithText(TextButton, 'Sí, cancelar');

  group('CancelBookingDialog messages', () {
    testWidgets('shows the refund amount when the student gets money back', (
      tester,
    ) async {
      stubPreview(refundPreview);

      await openDialog(tester, buildBooking());

      expect(
        find.text('Se devolverán \$50.000 a tu saldo del club'),
        findsOneWidget,
      );
      expect(
        find.text('¿Seguro que quieres cancelar tu clase con Ana Gómez?'),
        findsOneWidget,
      );
    });

    testWidgets('warns there is no refund outside the window', (tester) async {
      stubPreview(
        const CancellationPreviewModel(
          allowed: true,
          withinWindow: false,
          windowHours: 48,
          paidAmount: 50000,
          refundAmount: 0,
        ),
      );

      await openDialog(tester, buildBooking());

      expect(
        find.text('Faltan menos de 48 horas: no hay devolución'),
        findsOneWidget,
      );
    });

    testWidgets('says the booking is free to cancel when nothing was paid', (
      tester,
    ) async {
      stubPreview(
        const CancellationPreviewModel(
          allowed: true,
          withinWindow: false,
          windowHours: 24,
          paidAmount: 0,
          refundAmount: 0,
        ),
      );

      await openDialog(tester, buildBooking());

      expect(
        find.text('Esta reserva no tiene pagos. Se cancelará sin costo'),
        findsOneWidget,
      );
    });

    testWidgets('talks about the court rental instead of a class', (
      tester,
    ) async {
      stubPreview(refundPreview);

      await openDialog(
        tester,
        buildBooking(
          serviceType: 'court_rental',
          court: CourtBookingModel(
            id: 'court-1',
            name: 'Cancha 2',
            type: 'tennis',
            price: 25000,
          ),
        ),
      );

      expect(
        find.text('¿Seguro que quieres cancelar tu alquiler de Cancha 2?'),
        findsOneWidget,
      );
      expect(find.textContaining('tu clase con'), findsNothing);
    });

    testWidgets('shows the server reason and blocks confirming', (
      tester,
    ) async {
      stubPreview(
        const CancellationPreviewModel(
          allowed: false,
          reason: 'No se puede cancelar una reserva que ya comenzó',
          withinWindow: false,
          windowHours: 24,
          paidAmount: 50000,
          refundAmount: 0,
        ),
      );

      await openDialog(tester, buildBooking());

      expect(
        find.text('No se puede cancelar una reserva que ya comenzó'),
        findsOneWidget,
      );
      expect(tester.widget<TextButton>(confirmButton()).onPressed, isNull);
    });

    testWidgets('blocks cancelling when the club is suspended', (tester) async {
      stubPreview(refundPreview);
      final suspendedTenant = TenantModel(
        id: 'tenant-1',
        name: 'Test Center',
        slug: 'test-center',
        isActive: true,
        tenantActive: false,
      );

      await openDialog(tester, buildBooking(), tenant: suspendedTenant);

      expect(find.text('club suspendido'), findsOneWidget);
      expect(tester.widget<TextButton>(confirmButton()).onPressed, isNull);
    });

    testWidgets('shows a friendly error when the preview fails', (
      tester,
    ) async {
      when(
        () => repository.getCancellationPreview('booking-1'),
      ).thenThrow(NetworkException.noConnection());

      await openDialog(tester, buildBooking());

      expect(
        find.text('Revisa tu conexión a internet e inténtalo de nuevo.'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
      expect(tester.widget<TextButton>(confirmButton()).onPressed, isNull);
    });
  });

  group('CancelBookingDialog submit', () {
    testWidgets('closes with the result after cancelling', (tester) async {
      stubPreview(refundPreview);
      when(() => repository.cancelBooking('booking-1')).thenAnswer(
        (_) async => const CancellationResultModel(
          bookingId: 'booking-1',
          status: 'cancelled',
          refundedAmount: 50000,
          withinWindow: true,
        ),
      );

      await openDialog(tester, buildBooking());
      await tester.tap(confirmButton());
      await tester.pumpAndSettle();

      expect(find.byType(CancelBookingDialog), findsNothing);
      expect(dialogResult?.refundedAmount, 50000);
      verify(() => repository.cancelBooking('booking-1')).called(1);
    });

    testWidgets('sends one request on a double tap and shows loading', (
      tester,
    ) async {
      stubPreview(refundPreview);
      final pending = Completer<CancellationResultModel>();
      when(
        () => repository.cancelBooking('booking-1'),
      ).thenAnswer((_) => pending.future);

      await openDialog(tester, buildBooking());
      final button = confirmButton();
      await tester.tap(button);
      await tester.tap(button, warnIfMissed: false);
      await tester.pump();

      verify(() => repository.cancelBooking('booking-1')).called(1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester.widget<TextButton>(find.byType(TextButton).last).onPressed,
        isNull,
      );

      pending.complete(
        const CancellationResultModel(
          bookingId: 'booking-1',
          status: 'cancelled',
          refundedAmount: 0,
          withinWindow: true,
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('shows a friendly error and allows retrying', (tester) async {
      stubPreview(refundPreview);
      when(
        () => repository.cancelBooking('booking-1'),
      ).thenThrow(DomainException('La reserva ya está cancelada'));

      await openDialog(tester, buildBooking());
      await tester.tap(confirmButton());
      await tester.pumpAndSettle();

      expect(find.text('La reserva ya está cancelada'), findsOneWidget);
      expect(find.byType(CancelBookingDialog), findsOneWidget);
      expect(tester.widget<TextButton>(confirmButton()).onPressed, isNotNull);
      expect(dialogResult, isNull);
    });
  });
}
