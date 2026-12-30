import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:tennis_management/core/utils/club_time.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/professor/presentation/widgets/schedule_widget.dart';
import 'package:tennis_management/features/professor/presentation/providers/professor_provider.dart';
import 'package:tennis_management/features/professor/domain/models/class_schedule_model.dart';
import 'package:tennis_management/features/professor/domain/repositories/professor_repository.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/features/tenant/domain/models/tenant_model.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  group('ScheduleWidget', () {
    testWidgets('should display schedule widget', (WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          scheduleByDateProvider(
            DateTime.now(),
          ).overrideWith((ref) async => <ClassScheduleModel>[]),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: Scaffold(body: ScheduleWidget())),
        ),
      );

      await tester.pumpAndSettle();

      // Widget should be rendered
      expect(find.byType(ScheduleWidget), findsOneWidget);

      container.dispose();
    });

    testWidgets('should display empty state when no classes', (
      WidgetTester tester,
    ) async {
      final container = ProviderContainer(
        overrides: [
          scheduleByDateProvider(
            DateTime.now(),
          ).overrideWith((ref) async => <ClassScheduleModel>[]),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: Scaffold(body: ScheduleWidget())),
        ),
      );

      await tester.pumpAndSettle();

      // Should display empty state or schedule widget
      expect(find.byType(ScheduleWidget), findsOneWidget);

      container.dispose();
    });

    ClassScheduleModel buildClass({
      Duration startsIn = const Duration(hours: -1),
      double price = 50000,
      String status = 'confirmed',
      String? tenantName,
    }) {
      final start = clubNow().add(startsIn);
      return ClassScheduleModel(
        id: 'class-1',
        studentName: 'Ana Gómez',
        studentId: 'student-1',
        startTime: start,
        endTime: start.add(const Duration(hours: 1)),
        type: 'individual_class',
        status: status,
        price: price,
        tenantName: tenantName,
      );
    }

    TenantModel buildTenant({required bool tenantActive}) => TenantModel(
      id: 'tenant-1',
      name: 'Test Center',
      slug: 'test-center',
      isActive: true,
      tenantActive: tenantActive,
    );

    Future<void> pumpWithTenant(
      WidgetTester tester,
      ProviderContainer container,
    ) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: Scaffold(body: ScheduleWidget())),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows agenda read-only when club is suspended', (
      tester,
    ) async {
      final now = DateTime.now();
      final container = ProviderContainer(
        overrides: [
          scheduleByDateProvider(
            DateTime(now.year, now.month, now.day),
          ).overrideWith((ref) async => [buildClass()]),
          currentTenantProvider.overrideWith(
            (ref) async => buildTenant(tenantActive: false),
          ),
        ],
      );

      await pumpWithTenant(tester, container);

      expect(find.text('club suspendido'), findsOneWidget);
      expect(find.byTooltip('Completar clase'), findsNothing);
      expect(find.byTooltip('Cancelar reserva'), findsNothing);
      expect(find.text('Ana Gómez'), findsOneWidget);

      container.dispose();
    });

    testWidgets('keeps agenda actions when club is active', (tester) async {
      final now = DateTime.now();
      final container = ProviderContainer(
        overrides: [
          scheduleByDateProvider(
            DateTime(now.year, now.month, now.day),
          ).overrideWith((ref) async => [buildClass()]),
          currentTenantProvider.overrideWith(
            (ref) async => buildTenant(tenantActive: true),
          ),
        ],
      );

      await pumpWithTenant(tester, container);

      expect(find.text('club suspendido'), findsNothing);
      expect(find.byTooltip('Completar clase'), findsOneWidget);
      expect(find.byTooltip('Cancelar reserva'), findsOneWidget);

      container.dispose();
    });

    testWidgets('lists the class with its time block and value', (
      tester,
    ) async {
      final now = DateTime.now();
      final container = ProviderContainer(
        overrides: [
          scheduleByDateProvider(
            DateTime(now.year, now.month, now.day),
          ).overrideWith((ref) async => [buildClass()]),
          currentTenantProvider.overrideWith(
            (ref) async => buildTenant(tenantActive: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      await pumpWithTenant(tester, container);

      expect(find.byType(GlassListRow), findsOneWidget);
      expect(find.byType(GlassListTimeBlock), findsOneWidget);
      expect(find.text('\$50.000'), findsOneWidget);
      expect(find.text('Confirmada'), findsOneWidget);
    });

    Future<void> pumpClass(
      WidgetTester tester,
      ClassScheduleModel classData, {
      ProfessorRepository? repository,
    }) async {
      final now = DateTime.now();
      final container = ProviderContainer(
        overrides: [
          scheduleByDateProvider(
            DateTime(now.year, now.month, now.day),
          ).overrideWith((ref) async => [classData]),
          currentTenantProvider.overrideWith(
            (ref) async => buildTenant(tenantActive: true),
          ),
          if (repository != null)
            professorRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      await pumpWithTenant(tester, container);
    }

    testWidgets('tags a pending booking as awaiting confirmation', (
      tester,
    ) async {
      await pumpClass(tester, buildClass(status: 'pending'));

      expect(find.text('Por confirmar'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(find.text('Confirmada'), findsNothing);
    });

    testWidgets('joins type, duration and club in one line', (tester) async {
      await pumpClass(tester, buildClass(tenantName: 'Biosalud'));

      expect(find.text('Individual · 1 h · Biosalud'), findsOneWidget);
    });

    testWidgets('shows a muted count labelled for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpClass(tester, buildClass());

      expect(find.text('· 1'), findsOneWidget);
      expect(find.bySemanticsLabel('1 clase'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('cancels only after confirming, from a small text button', (
      tester,
    ) async {
      final repository = _RecordingRepository();
      await pumpClass(tester, buildClass(), repository: repository);
      final button = find.widgetWithText(TextButton, 'Cancelar');

      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      expect(
        tester.getCenter(button).dy,
        moreOrLessEquals(
          tester.getCenter(find.text('Confirmada')).dy,
          epsilon: 1,
        ),
      );

      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(repository.cancelled, isNull);

      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancelar Reserva'));
      await tester.pumpAndSettle();
      expect(repository.cancelled, 'class-1');
    });

    FilledButton confirmButton(WidgetTester tester) =>
        tester.widget(find.widgetWithText(FilledButton, 'Completar'));

    testWidgets('offers completing only once the class started', (
      tester,
    ) async {
      await pumpClass(tester, buildClass(startsIn: const Duration(hours: 1)));

      expect(find.byTooltip('Completar clase'), findsNothing);
      expect(find.byTooltip('Cancelar reserva'), findsOneWidget);
    });

    testWidgets('reads a dotted amount as whole pesos', (tester) async {
      final repository = _RecordingRepository();
      await pumpClass(tester, buildClass(), repository: repository);
      await tester.tap(find.byTooltip('Completar clase'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '50.000');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Completar'));
      await tester.pumpAndSettle();

      expect(repository.amount, 50000);
    });

    testWidgets('blocks a received payment without a positive amount', (
      tester,
    ) async {
      await pumpClass(tester, buildClass(price: 0));
      await tester.tap(find.byTooltip('Completar clase'));
      await tester.pumpAndSettle();

      expect(confirmButton(tester).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '0');
      await tester.pump();
      expect(confirmButton(tester).onPressed, isNull);
      expect(find.text('Ingresa un monto mayor que 0'), findsOneWidget);

      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      expect(confirmButton(tester).onPressed, isNotNull);
    });

    testWidgets('reports the failure when completing a class fails', (
      tester,
    ) async {
      final now = DateTime.now();
      final repository = _FailingRepository();
      final container = ProviderContainer(
        overrides: [
          scheduleByDateProvider(
            DateTime(now.year, now.month, now.day),
          ).overrideWith((ref) async => [buildClass()]),
          currentTenantProvider.overrideWith(
            (ref) async => buildTenant(tenantActive: true),
          ),
          professorRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      await pumpWithTenant(tester, container);
      await tester.tap(find.byTooltip('Completar clase'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Completar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Clase completada'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Procesando...'), findsNothing);
    });
  });

  group('ScheduleWidget day strip', () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime day(int offset) =>
        DateTime(today.year, today.month, today.day + offset);
    String label(DateTime date) =>
        DateFormat("EEEE d 'de' MMMM", 'es').format(date);

    Future<void> pump(WidgetTester tester, {double scale = 1}) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            scheduleByDateProvider.overrideWith(
              (ref, date) async => <ClassScheduleModel>[],
            ),
            currentTenantProvider.overrideWith((ref) async => null),
          ],
          child: MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('en'), Locale('es')],
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(child: ScheduleWidget()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('starts at yesterday with today selected', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      final yesterday = tester.getTopLeft(find.byKey(ValueKey(day(-1))));
      expect(yesterday.dx, tester.getTopLeft(find.text('Clases')).dx);
      expect(
        tester.getSemantics(find.byKey(ValueKey(today))),
        isSemantics(
          label: 'hoy, ${label(today)}',
          isButton: true,
          isSelected: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('selects the tapped day', (tester) async {
      await pump(tester);

      await tester.tap(find.byKey(ValueKey(day(1))));
      await tester.pumpAndSettle();

      expect(
        find.text('No tienes clases programadas para mañana'),
        findsOneWidget,
      );
      expect(find.text('· 0'), findsOneWidget);
    });

    testWidgets('re-centres on a picked date outside the strip', (
      tester,
    ) async {
      await pump(tester);
      final picked = DateTime(today.year, today.month + 3, 15);

      await tester.tap(find.byTooltip('Elegir fecha'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Mes siguiente'));
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('15'),
        ),
      );
      await tester.tap(find.text('ACEPTAR'));
      await tester.pumpAndSettle();

      final chip = tester.getRect(find.byKey(ValueKey(picked)));
      expect(chip.left, greaterThanOrEqualTo(0));
      expect(chip.right, lessThanOrEqualTo(320));
      expect(find.byKey(ValueKey(today)), findsNothing);
    });

    testWidgets('does not overflow at 320px with text scale 2', (tester) async {
      await pump(tester, scale: 2);

      expect(tester.takeException(), isNull);
      final size = tester.getSize(find.byKey(ValueKey(today)));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });
  });
}

class _RecordingRepository extends Fake implements ProfessorRepository {
  double? amount;
  String? cancelled;

  @override
  Future<void> cancelBooking(String scheduleId, {String? reason}) async {
    cancelled = scheduleId;
  }

  @override
  Future<void> completeClass(
    String scheduleId, {
    double? paymentAmount,
    String? paymentStatus,
  }) async {
    amount = paymentAmount;
  }
}

class _FailingRepository extends Fake implements ProfessorRepository {
  @override
  Future<void> completeClass(
    String scheduleId, {
    double? paymentAmount,
    String? paymentStatus,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    throw Exception('fail');
  }
}
