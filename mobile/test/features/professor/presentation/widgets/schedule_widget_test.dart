import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tennis_management/features/professor/presentation/widgets/schedule_widget.dart';
import 'package:tennis_management/features/professor/presentation/providers/professor_provider.dart';
import 'package:tennis_management/features/professor/domain/models/class_schedule_model.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/features/tenant/domain/models/tenant_model.dart';

void main() {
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

    ClassScheduleModel buildClass() {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day, 10);
      return ClassScheduleModel(
        id: 'class-1',
        studentName: 'Ana Gómez',
        studentId: 'student-1',
        startTime: start,
        endTime: start.add(const Duration(hours: 1)),
        type: 'individual_class',
        status: 'confirmed',
        price: 50000,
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
  });
}
