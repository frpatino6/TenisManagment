import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/professor/domain/models/analytics_chart_data.dart';
import 'package:tennis_management/features/professor/presentation/widgets/analytics_chart_widget.dart';
import 'package:tennis_management/features/professor/presentation/widgets/interactive_chart_widget.dart'
    as interactive;

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );

  testWidgets('un solo mes se muestra como fila con su valor', (tester) async {
    await pump(
      tester,
      const AnalyticsChartWidget(
        chartData: AnalyticsChartData(
          title: 'Ingresos por Mes',
          type: ChartType.line,
          data: [ChartDataPoint(label: 'Dic', value: 768000)],
          yAxisLabel: r'Ingresos ($)',
        ),
      ),
    );

    expect(find.text('Dic'), findsOneWidget);
    expect(find.textContaining('768'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la tendencia tiene ejes con etiquetas', (tester) async {
    await pump(
      tester,
      const interactive.InteractiveChartWidget(
        title: 'Tendencia',
        xAxisLabel: 'Período',
        yAxisLabel: 'Número de Clases',
        data: [
          interactive.ChartDataPoint(label: 'Jul', value: 0),
          interactive.ChartDataPoint(label: 'Dic', value: 12),
        ],
      ),
    );

    for (final text in [
      'Número de Clases',
      'Máximo: 12',
      'Jul',
      'Dic',
      'Período',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
  });
}
