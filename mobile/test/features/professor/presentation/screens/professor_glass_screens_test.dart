import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/professor/domain/models/analytics_chart_data.dart';
import 'package:tennis_management/features/professor/domain/models/analytics_metric.dart';
import 'package:tennis_management/features/professor/domain/models/analytics_overview.dart';
import 'package:tennis_management/features/professor/domain/models/professor_model.dart';
import 'package:tennis_management/features/professor/domain/models/student_model.dart';
import 'package:tennis_management/features/professor/domain/repositories/analytics_repository.dart';
import 'package:tennis_management/features/professor/presentation/providers/analytics_provider.dart';
import 'package:tennis_management/features/professor/presentation/providers/professor_provider.dart';
import 'package:tennis_management/features/professor/presentation/providers/students_provider.dart';
import 'package:tennis_management/features/professor/presentation/screens/analytics_dashboard_screen.dart';
import 'package:tennis_management/features/professor/presentation/screens/edit_profile_screen.dart';
import 'package:tennis_management/features/professor/presentation/screens/metric_detail_screen.dart';
import 'package:tennis_management/features/professor/presentation/screens/student_profile_screen.dart';
import 'package:tennis_management/features/professor/presentation/screens/students_list_screen.dart';
import 'package:tennis_management/features/professor/presentation/widgets/analytics_chart_widget.dart';

class _FakeAnalyticsRepository implements AnalyticsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _metric = AnalyticsMetric(
  title: 'Ingresos totales del período seleccionado',
  value: '\$1.200',
  change: '+5%',
  subtitle: 'Este mes',
  icon: 'money',
  color: '#4CAF50',
);

final _student = StudentModel(
  id: 'student-1',
  name: 'Ana Pérez',
  email: 'ana@example.com',
  phone: '3000000000',
  membershipType: MembershipType.premium,
  balance: 10,
);

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    Brightness brightness = Brightness.light,
    Size size = const Size(411, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.professor),
          currentTenantSuspendedProvider.overrideWith((ref) => false),
          studentsListProvider.overrideWith((ref) async => [_student]),
          studentProfileProvider.overrideWith((ref, id) async => _student),
          analyticsRepositoryProvider.overrideWithValue(
            _FakeAnalyticsRepository(),
          ),
          analyticsOverviewProvider.overrideWith(
            (ref, filters) async => AnalyticsOverview(
              metrics: const [_metric],
              charts: const [
                AnalyticsChartData(
                  title: 'Ingresos',
                  type: ChartType.pie,
                  data: [],
                ),
              ],
              lastUpdated: DateTime.now(),
              period: 'month',
            ),
          ),
          professorInfoProvider.overrideWith(
            (ref) => Future<ProfessorModel>.error('sin datos'),
          ),
        ],
        child: MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FrostedScaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      testWidgets('analytics dashboard', (tester) async {
        await pump(
          tester,
          const AnalyticsDashboardScreen(),
          brightness: brightness,
        );
        expect(find.text('Métricas Principales'), findsOneWidget);
      });

      testWidgets('metric detail', (tester) async {
        await pump(
          tester,
          const MetricDetailScreen(metric: _metric),
          brightness: brightness,
        );
        expect(find.text('Valor Actual'), findsOneWidget);
        expect(find.text('\$1.200'), findsOneWidget);
      });

      testWidgets('students list', (tester) async {
        await pump(tester, const StudentsListScreen(), brightness: brightness);
        expect(find.text('Ana Pérez'), findsOneWidget);
      });

      testWidgets('student profile', (tester) async {
        await pump(
          tester,
          const StudentProfileScreen(studentId: 'student-1'),
          brightness: brightness,
        );
        expect(find.text('Información Financiera'), findsOneWidget);
      });

      testWidgets('edit profile', (tester) async {
        await pump(tester, const EditProfileScreen(), brightness: brightness);
        expect(find.text('Guardar Cambios'), findsOneWidget);
      });
    });
  }

  for (final screen in <String, Widget>{
    'analytics dashboard': const AnalyticsDashboardScreen(),
    'metric detail': const MetricDetailScreen(metric: _metric),
    'edit profile': const EditProfileScreen(),
  }.entries) {
    testWidgets('${screen.key} fits 360x800 at text scale 2.0', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pump(tester, screen.value, size: const Size(360, 800));
    });
  }

  testWidgets('bar chart keeps each label on one line', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AnalyticsChartWidget(
            height: 250,
            chartData: AnalyticsChartData(
              title: 'Clases por Tipo',
              type: ChartType.bar,
              data: [
                ChartDataPoint(label: 'Individual', value: 3),
                ChartDataPoint(label: 'Grupal', value: 1),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.widget<Text>(find.text('Individual')).maxLines, 1);
    expect(tester.takeException(), isNull);
  });
}
