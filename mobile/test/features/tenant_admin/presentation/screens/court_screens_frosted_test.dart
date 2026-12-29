import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/court_block_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_court_model.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/court_block_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/admin_court_grid_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_courts_list_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_create_court_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_edit_court_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/court_blocks_sheet.dart';

const _court = TenantCourtModel(
  id: 'c1',
  name: 'Cancha 1',
  type: 'tennis',
  price: 50000,
  isActive: true,
);

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  Brightness brightness,
) async {
  tester.view.physicalSize = const Size(411, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
        tenantCourtsProvider.overrideWith((ref) async => [_court]),
        adminCourtGridDataProvider.overrideWith(
          (ref, date) async =>
              AdminCourtGridData(courts: [_court], bookings: []),
        ),
        tenantInfoProvider.overrideWith((ref) async => throw Exception()),
        debtReportProvider.overrideWith((ref) async => throw Exception()),
        courtBlocksProvider.overrideWith(
          (ref, courtId) async => <CourtBlockModel>[],
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  final screens = <String, (Widget, String)>{
    'AdminCourtGridScreen': (const AdminCourtGridScreen(), 'Vista Canchas'),
    'TenantCourtsListScreen': (
      const TenantCourtsListScreen(),
      'Gestión de Canchas',
    ),
    'TenantCreateCourtScreen': (
      const TenantCreateCourtScreen(),
      'Nueva Cancha',
    ),
    'TenantEditCourtScreen': (
      const TenantEditCourtScreen(courtId: 'c1'),
      'Editar Cancha',
    ),
    'CourtBlocksSheet': (
      const Scaffold(body: CourtBlocksSheet(court: _court)),
      'Bloqueos de Cancha 1',
    ),
  };

  for (final entry in screens.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('${entry.key} renders in ${brightness.name}', (tester) async {
        final (screen, title) = entry.value;
        await _pump(tester, screen, brightness);

        expect(find.text(title), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets(
    'Hoy scrolls the grid to the current hour',
    (tester) async {
      await _pump(tester, const AdminCourtGridScreen(), Brightness.light);
      final horizontal = find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      );
      final controller = tester
          .widget<SingleChildScrollView>(horizontal.first)
          .controller!;
      controller.jumpTo(0);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hoy'));
      await tester.pumpAndSettle();

      expect(controller.offset, greaterThan(0));
    },
    skip: DateTime.now().hour < 9 || DateTime.now().hour > 20,
  );

  testWidgets('current time line ends with the court rows', (tester) async {
    await _pump(tester, const AdminCourtGridScreen(), Brightness.light);

    final line = tester.getRect(find.byKey(const Key('court-grid-now-line')));
    final court = tester.getRect(find.text('Cancha 1').first);
    expect(line.height, 64);
    expect(line.bottom, closeTo(court.center.dy + 32, 0.5));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sticky court column stays aligned with the grid', (
    tester,
  ) async {
    await _pump(tester, const AdminCourtGridScreen(), Brightness.dark);
    final horizontal = tester
        .widgetList<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .firstWhere((view) => view.scrollDirection == Axis.horizontal)
        .controller!;
    horizontal.jumpTo(0);
    await tester.pumpAndSettle();
    final header = tester.getRect(find.text('Cancha'));
    final court = tester.getRect(find.text('Cancha 1'));

    horizontal.jumpTo(200);
    await tester.pumpAndSettle();
    final sticky = find.byKey(const Key('court-grid-sticky-column'));
    Rect inSticky(String text) =>
        tester.getRect(find.descendant(of: sticky, matching: find.text(text)));
    expect(inSticky('Cancha').topLeft, header.topLeft);
    expect(inSticky('Cancha 1').topLeft, court.topLeft);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('grid fills the width when nothing is scrolled', (tester) async {
    await _pump(tester, const AdminCourtGridScreen(), Brightness.light);
    for (final view in tester.widgetList<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    )) {
      view.controller!.jumpTo(0);
    }
    await tester.pumpAndSettle();

    final horizontal = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    expect(tester.getSize(horizontal).width, 411);
    expect(find.text('Cancha 1').hitTestable(), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
