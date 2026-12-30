// ignore_for_file: depend_on_referenced_packages
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/professor/domain/models/professor_schedule_model.dart';
import 'package:tennis_management/features/professor/presentation/providers/professor_provider.dart';
import 'package:tennis_management/features/professor/presentation/screens/manage_schedules_screen.dart';

import '../../../../helpers/large_text.dart';

ProfessorScheduleModel _schedule(
  String id,
  int hour, {
  bool isAvailable = true,
  bool isBlocked = false,
  String? studentName,
}) {
  return ProfessorScheduleModel(
    id: id,
    date: DateTime.utc(2099, 1, 3),
    startTime: DateTime.utc(2099, 1, 3, hour),
    endTime: DateTime.utc(2099, 1, 3, hour + 1),
    type: 'individual',
    isAvailable: isAvailable,
    isBlocked: isBlocked,
    blockReason: isBlocked ? 'Almuerzo' : null,
    studentName: studentName,
    price: 50,
  );
}

final _schedules = [
  _schedule('a', 8),
  _schedule('b', 10, isAvailable: false, studentName: 'Ana Ruiz'),
  _schedule('c', 12, isBlocked: true),
];

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    await initializeDateFormatting();
  });

  Widget scoped(Widget app, {bool suspended = false}) {
    return ProviderScope(
      overrides: [
        frostedPaletteProvider.overrideWithValue(FrostedPalette.professor),
        currentTenantSuspendedProvider.overrideWith((ref) => suspended),
        currentTenantProvider.overrideWith((ref) async => null),
        professorSchedulesProvider.overrideWith((ref) async => _schedules),
      ],
      child: app,
    );
  }

  Future<void> pump(WidgetTester tester, {bool suspended = false}) async {
    tester.view.physicalSize = const Size(411, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      scoped(
        const MaterialApp(home: ManageSchedulesScreen()),
        suspended: suspended,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('groups every schedule of a day with its actions', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(GlassListGroup), findsOneWidget);
    expect(find.text('Sábado 3 ene'), findsOneWidget);
    expect(find.text('3 horarios'), findsOneWidget);
    expect(find.byType(GlassListRow), findsNWidgets(3));
    expect(find.text('Ana Ruiz'), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);
    expect(find.text('Reservado'), findsOneWidget);
    expect(find.text('Bloqueado'), findsOneWidget);
    expect(find.text('Bloquear'), findsOneWidget);
    expect(find.text('Desbloquear'), findsOneWidget);
    expect(find.text('Eliminar'), findsNWidgets(2));
  });

  for (final brightness in Brightness.values) {
    testWidgets('tells the three states apart in ${brightness.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        scoped(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const ManageSchedulesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Finder rowOf(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byType(GlassListRow),
      );
      Finder fillOf(String label) => find.ancestor(
        of: rowOf(label),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Material &&
              w.type == MaterialType.canvas &&
              w.color != null &&
              w.color!.a < 1 &&
              w.color!.a > 0,
        ),
      );

      expect(fillOf('Reservado'), findsOneWidget);
      expect(fillOf('Bloqueado'), findsOneWidget);
      expect(fillOf('Disponible'), findsNothing);
      expect(find.byIcon(Icons.event_available), findsOneWidget);
      expect(find.byIcon(Icons.block), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);

      for (final label in ['Reservado', 'Bloqueado', 'Disponible']) {
        final context = tester.element(rowOf(label));
        final row = tester.widget<GlassListRow>(rowOf(label));
        final status = row.status! as GlassListStatus;
        final isDark = brightness == Brightness.dark;
        const palette = FrostedPalette.professor;
        final glass = (isDark ? palette.darkGlass : Colors.white).withValues(
          alpha: isDark
              ? FrostedPanel.darkBottomFillAlpha
              : FrostedPanel.minFillAlpha,
        );
        final fill = fillOf(label).evaluate().isEmpty
            ? Colors.transparent
            : tester.widget<Material>(fillOf(label)).color!;
        for (final base
            in isDark ? palette.darkBackground : palette.lightBackground) {
          final background = Color.alphaBlend(
            fill,
            Color.alphaBlend(glass, base),
          );
          for (final color in [
            status.tagColor!,
            row.textColor ?? Theme.of(context).colorScheme.onSurface,
          ]) {
            expect(
              _contrast(Color.alphaBlend(color, background), background),
              greaterThanOrEqualTo(4.5),
              reason: '$label $color on $background',
            );
          }
        }
      }
    });
  }

  testWidgets('filters with compact chips, Todos first', (tester) async {
    await pump(tester);

    final labels = tester
        .widgetList<FilterChip>(find.byType(FilterChip))
        .map((chip) => (chip.label as Text).data);
    expect(labels, [
      'Todos (3)',
      'Reservados (1)',
      'Disponibles (1)',
      'Bloqueados (1)',
    ]);

    await tester.tap(find.text('Reservados (1)'));
    await tester.pumpAndSettle();

    expect(find.byType(GlassListRow), findsOneWidget);
    expect(find.text('1 horario'), findsOneWidget);
    expect(find.text('Eliminar'), findsNothing);
  });

  testWidgets('each action opens its dialog', (tester) async {
    await pump(tester);

    for (final entry in {
      'Desbloquear': 'Desbloquear Horario',
      'Eliminar': 'Eliminar Horario',
      'Bloquear': 'Motivo (opcional)',
    }.entries) {
      await tester.tap(find.text(entry.key).first);
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('is read only when the club is suspended', (tester) async {
    await pump(tester, suspended: true);

    expect(find.byType(GlassListRow), findsNWidgets(3));
    expect(find.text('Bloquear'), findsNothing);
    expect(find.text('Desbloquear'), findsNothing);
    expect(find.text('Eliminar'), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits a small phone with large text in ${brightness.name}', (
      tester,
    ) async {
      useSmallPhone(tester);
      await tester.pumpWidget(
        scoped(largeTextApp(const ManageSchedulesScreen(), brightness)),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Desbloquear'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(tester.takeException(), isNull);
    });
  }
}
