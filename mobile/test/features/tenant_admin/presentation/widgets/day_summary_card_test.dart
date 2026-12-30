import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/day_summary_model.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/day_summary_card.dart';

void main() {
  const summary = DaySummaryModel(
    date: '2026-12-29',
    totalBookings: 6,
    confirmedBookings: 4,
    pendingBookings: 2,
    collected: 120000,
    receivable: 45000,
    studentCredit: 30000,
  );

  Widget app(Future<DaySummaryModel> Function() buildSummary) {
    return ProviderScope(
      retry: (_, _) => null,
      overrides: [daySummaryProvider.overrideWith((ref) => buildSummary())],
      child: const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: DaySummaryCard())),
      ),
    );
  }

  testWidgets('shows the hero, pending rows and student credit', (
    tester,
  ) async {
    await tester.pumpWidget(app(() async => summary));
    await tester.pumpAndSettle();

    for (final text in [
      'Resumen de hoy',
      'Cobrado hoy',
      r'$120.000',
      '6 reservas hoy · 4 confirmadas',
      '2 reservas por confirmar',
      r'Por cobrar $45.000',
      'Saldo a favor de alumnos',
      r'$30.000',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.text('Todo al día'), findsNothing);
    expect(find.byType(FrostedPanel), findsOneWidget);
  });

  testWidgets('shows a calm row when nothing is pending', (tester) async {
    const calm = DaySummaryModel(
      date: '2026-12-29',
      totalBookings: 0,
      confirmedBookings: 0,
      pendingBookings: 0,
      collected: 7000,
      receivable: 0,
      studentCredit: 0,
    );

    await tester.pumpWidget(app(() async => calm));
    await tester.pumpAndSettle();

    expect(find.text('Todo al día'), findsOneWidget);
    expect(find.text('0 reservas hoy'), findsOneWidget);
    expect(find.textContaining('por confirmar'), findsNothing);
    expect(find.textContaining('Por cobrar'), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  Future<ProviderContainer> pumpRouted(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: DaySummaryCard()),
        ),
        for (final path in [
          '/tenant-admin-home/bookings',
          '/tenant-admin-home/reports/debts',
        ])
          GoRoute(
            path: path,
            builder: (_, _) => Scaffold(body: Text(path)),
          ),
      ],
    );
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [daySummaryProvider.overrideWith((ref) async => summary)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('opens the bookings list filtered to pending and restores it', (
    tester,
  ) async {
    final container = await pumpRouted(tester);

    await tester.tap(find.text('2 reservas por confirmar'));
    await tester.pumpAndSettle();

    expect(find.text('/tenant-admin-home/bookings'), findsOneWidget);
    expect(container.read(bookingStatusFilterProvider), 'pending');

    GoRouter.of(tester.element(find.text('/tenant-admin-home/bookings'))).pop();
    await tester.pumpAndSettle();

    expect(container.read(bookingStatusFilterProvider), isNull);
  });

  testWidgets('opens the debt report from the receivable row', (tester) async {
    await pumpRouted(tester);

    await tester.tap(find.text(r'Por cobrar $45.000'));
    await tester.pumpAndSettle();

    expect(find.text('/tenant-admin-home/reports/debts'), findsOneWidget);
  });

  testWidgets('retries after an error', (tester) async {
    var calls = 0;

    await tester.pumpWidget(
      app(() async {
        calls++;
        if (calls == 1) throw Exception('boom');
        return summary;
      }),
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('boom'), findsNothing);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text(r'$120.000'), findsOneWidget);
  });

  testWidgets('shows loading indicator while loading', (tester) async {
    final completer = Completer<DaySummaryModel>();

    await tester.pumpWidget(app(() => completer.future));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Resumen de hoy'), findsOneWidget);
  });

  testWidgets('refetches when its screen comes back to the front', (
    tester,
  ) async {
    var calls = 0;

    await tester.pumpWidget(
      app(() async {
        calls++;
        return summary;
      }),
    );
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    expect(calls, 1);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(calls, 2);
  });
}
