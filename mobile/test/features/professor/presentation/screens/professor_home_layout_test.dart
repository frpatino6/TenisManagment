import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/utils/club_time.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/professor/domain/models/class_schedule_model.dart';
import 'package:tennis_management/features/professor/domain/models/professor_model.dart';
import 'package:tennis_management/features/professor/presentation/providers/professor_provider.dart';
import 'package:tennis_management/features/professor/presentation/screens/professor_home_screen.dart';
import 'package:tennis_management/features/professor/presentation/widgets/schedule_widget.dart';
import 'package:tennis_management/features/professor/presentation/widgets/tenant_selector_widget.dart';
import 'package:tennis_management/features/tenant/domain/models/tenant_model.dart';

class _FailingAuthNotifier extends AuthNotifier {
  @override
  AsyncValue<UserModel?> build() => const AsyncValue.data(null);

  @override
  Future<void> signOut() async => throw Exception('network');
}

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tenant = TenantModel(
    id: 'tenant-1',
    name: 'Club de Tenis Central',
    slug: 'club-central',
    isActive: true,
  );

  Future<void> pumpHome(
    WidgetTester tester, {
    double scale = 1,
    int classCount = 1,
    int tenantCount = 2,
  }) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(_FailingAuthNotifier.new),
          professorInfoProvider.overrideWith(
            (ref) async => ProfessorModel(
              id: '1',
              name: 'Carlos Rodríguez',
              email: 'carlos.rodriguez@example.com',
              hourlyRate: 50,
              specialties: ['Tenis'],
              experienceYears: 5,
              totalStudents: 10,
              totalClasses: 50,
              monthlyEarnings: 1000,
              weeklyEarnings: 250,
              rating: 4.5,
            ),
          ),
          professorTenantsProvider.overrideWith(
            (ref) async => [
              tenant,
              if (tenantCount > 1)
                TenantModel(
                  id: 'tenant-2',
                  name: 'Otro Club',
                  slug: 'otro',
                  isActive: true,
                ),
            ],
          ),
          currentTenantProvider.overrideWith((ref) async => tenant),
          scheduleByDateProvider.overrideWith(
            (ref, date) async => [
              if (date == today)
                for (var i = 0; i < classCount; i++)
                  ClassScheduleModel(
                    id: 'class-$i',
                    studentName: 'Ana Gómez',
                    studentId: 'student-1',
                    startTime: clubNow().subtract(Duration(hours: i + 1)),
                    endTime: clubNow().subtract(Duration(hours: i)),
                    type: 'individual_class',
                    status: 'confirmed',
                    price: 50000,
                    tenantName: tenant.name,
                  ),
            ],
          ),
          todayScheduleProvider.overrideWith((ref) async => []),
          earningsStatsProvider.overrideWith(
            (ref) async => <String, dynamic>{
              'monthlyEarnings': 12500000,
              'weeklyEarnings': 3250000,
              'totalEarnings': 98000000,
              'pendingTotalEarnings': 1500000,
              'classesThisMonth': 20,
            },
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const ProfessorHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('has no overflow at 360x740 with text scale $scale', (
      tester,
    ) async {
      await pumpHome(tester, scale: scale);

      expect(tester.takeException(), isNull);
      expect(find.text('Clases'), findsOneWidget);
      expect(find.text('1 clase'), findsOneWidget);
      final label = DateFormat('MMMM yyyy', 'es').format(clubNow());
      expect(
        find.text('${label[0].toUpperCase()}${label.substring(1)}'),
        findsOneWidget,
      );
    });
  }

  testWidgets('shows today classes without scrolling with one center', (
    tester,
  ) async {
    await pumpHome(tester, tenantCount: 1);

    expect(find.byType(TenantSelectorWidget), findsOneWidget);
    expect(find.byTooltip('Seleccionar centro'), findsNothing);
    expect(find.text('Hola, Carlos Rodríguez'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.byType(ScheduleWidget)).dy,
      lessThanOrEqualTo(740),
    );
  });

  testWidgets('keeps the center on one compact header line', (tester) async {
    await pumpHome(tester);

    final selector = tester.getSize(find.byType(TenantSelectorWidget));
    expect(selector.height, inInclusiveRange(48, 72));
    expect(find.text(tenant.slug), findsNothing);
  });

  testWidgets('offers profile edition from the account menu', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Mi cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Editar perfil'), findsOneWidget);
  });

  testWidgets('tells the user when signing out fails', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Mi cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar Sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(
      find.text('No pudimos cerrar sesión. Inténtalo de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('empty message follows the selected day', (tester) async {
    await pumpHome(tester, classCount: 0);
    expect(find.text('No tienes clases programadas para hoy'), findsOneWidget);

    final tomorrow = find.byKey(
      ValueKey(DateTime(today.year, today.month, today.day + 1)),
    );
    await tester.ensureVisible(tomorrow);
    await tester.pumpAndSettle();
    await tester.tap(tomorrow);
    await tester.pumpAndSettle();

    expect(
      find.text('No tienes clases programadas para mañana'),
      findsOneWidget,
    );
  });

  testWidgets('groups have one titled panel each', (tester) async {
    await pumpHome(tester);

    for (final title in ['Clases', 'Acciones Rápidas', 'Ganancias']) {
      expect(find.text(title), findsOneWidget);
    }
    expect(
      find.descendant(
        of: find.byType(FrostedPanel),
        matching: find.byType(FrostedPanel),
      ),
      findsNothing,
    );
  });

  testWidgets('labels icon buttons', (tester) async {
    await pumpHome(tester);

    for (final tooltip in [
      'Mi cuenta',
      'Elegir fecha',
      'Seleccionar centro',
      'Completar clase',
      'Cancelar reserva',
    ]) {
      expect(find.byTooltip(tooltip), findsOneWidget, reason: tooltip);
    }
  });
}
