// ignore_for_file: depend_on_referenced_packages
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/professor/presentation/providers/professor_provider.dart';
import 'package:tennis_management/features/professor/presentation/screens/create_schedule_screen.dart';
import 'package:tennis_management/features/professor/presentation/screens/manage_schedules_screen.dart';
import 'package:tennis_management/features/professor/presentation/screens/pricing_config_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    await initializeDateFormatting();
  });

  Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(411, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.professor),
          currentTenantSuspendedProvider.overrideWith((ref) => false),
          currentTenantProvider.overrideWith((ref) async => null),
          professorSchedulesProvider.overrideWith((ref) async => []),
        ],
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('ManageSchedulesScreen shows its empty state on glass', (
    tester,
  ) async {
    await pumpScreen(tester, const ManageSchedulesScreen());

    expect(find.byType(FrostedScaffold), findsOneWidget);
    expect(find.text('No tienes horarios creados'), findsOneWidget);
  });

  testWidgets('CreateScheduleScreen renders its form on glass', (tester) async {
    await pumpScreen(tester, const CreateScheduleScreen());

    expect(find.byType(FrostedScaffold), findsOneWidget);
    expect(find.byType(FrostedSurface), findsOneWidget);
  });

  testWidgets('PricingConfigScreen renders its form on glass', (tester) async {
    await pumpScreen(tester, const PricingConfigScreen());

    expect(find.byType(FrostedScaffold), findsOneWidget);
    expect(find.text('Guardar Precios'), findsOneWidget);
  });
}
