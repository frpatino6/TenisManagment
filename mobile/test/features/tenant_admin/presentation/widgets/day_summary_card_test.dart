import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
      overrides: [daySummaryProvider.overrideWith((ref) => buildSummary())],
      child: const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: DaySummaryCard())),
      ),
    );
  }

  testWidgets('shows title and all six values when data is loaded', (
    tester,
  ) async {
    await tester.pumpWidget(app(() async => summary));
    await tester.pumpAndSettle();

    expect(find.text('Resumen del día'), findsOneWidget);
    expect(find.text('Reservas'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('Confirmadas'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Por confirmar'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Cobrado'), findsOneWidget);
    expect(find.text(r'$120.000'), findsOneWidget);
    expect(find.text('Por cobrar'), findsOneWidget);
    expect(find.text(r'$45.000'), findsOneWidget);
    expect(find.text('Saldo a favor'), findsOneWidget);
    expect(find.text(r'$30.000'), findsOneWidget);
  });

  testWidgets('shows empty state when there are no bookings', (tester) async {
    const empty = DaySummaryModel(
      date: '2026-12-29',
      totalBookings: 0,
      confirmedBookings: 0,
      pendingBookings: 0,
      collected: 0,
      receivable: 0,
      studentCredit: 0,
    );

    await tester.pumpWidget(app(() async => empty));
    await tester.pumpAndSettle();

    expect(find.text('Resumen del día'), findsOneWidget);
    expect(find.text('Sin datos'), findsOneWidget);
  });

  testWidgets('shows loading indicator while loading', (tester) async {
    final completer = Completer<DaySummaryModel>();

    await tester.pumpWidget(app(() => completer.future));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Resumen del día'), findsOneWidget);
  });
}
