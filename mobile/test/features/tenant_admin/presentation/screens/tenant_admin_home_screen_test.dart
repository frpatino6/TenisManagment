import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/utils/currency_utils.dart';
import 'package:tennis_management/features/matches/domain/models/club_pending_match.dart';
import 'package:tennis_management/features/matches/domain/repositories/match_repository.dart';
import 'package:tennis_management/features/matches/presentation/providers/match_providers.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_metrics_model.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_admin_home_screen.dart';

class MockMatchRepository extends Mock implements MatchRepository {}

MockMatchRepository emptyClubPending() {
  final matches = MockMatchRepository();
  when(
    () => matches.getClubPendingMatches(),
  ).thenAnswer((_) async => <ClubPendingMatch>[]);
  return matches;
}

void main() {
  testWidgets('shows billing action in quick actions', (tester) async {
    final metrics = TenantMetricsModel(
      bookings: const BookingsMetrics(total: 10),
      payments: const PaymentsMetrics(total: 5, revenue: 1200),
      users: const UsersMetrics(professors: 2, students: 12),
      courts: const CourtsMetrics(total: 3),
      topProfessors: const [],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tenantMetricsProvider.overrideWithValue(AsyncValue.data(metrics)),
          matchRepositoryProvider.overrideWithValue(emptyClubPending()),
        ],
        child: const MaterialApp(home: TenantAdminHomeScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Facturación'), findsOneWidget);
    expect(find.text('Ver ingresos'), findsOneWidget);
  });

  testWidgets('shows receivable and student credit apart from revenue', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final metrics = TenantMetricsModel(
      bookings: const BookingsMetrics(total: 10),
      payments: PaymentsMetrics.fromJson(const {
        'total': 5,
        'revenue': 1200,
        'receivable': 340,
        'studentCredit': 75,
      }),
      users: const UsersMetrics(professors: 2, students: 12),
      courts: const CourtsMetrics(total: 3),
      topProfessors: const [],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tenantMetricsProvider.overrideWithValue(AsyncValue.data(metrics)),
          matchRepositoryProvider.overrideWithValue(emptyClubPending()),
        ],
        child: const MaterialApp(home: TenantAdminHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Por cobrar'), findsOneWidget);
    expect(find.text(CurrencyUtils.format(340)), findsOneWidget);
    expect(find.text('Saldo a favor de alumnos'), findsOneWidget);
    expect(find.text(CurrencyUtils.format(75)), findsOneWidget);
    expect(find.text(CurrencyUtils.format(1200)), findsOneWidget);
  });

  testWidgets('shows club pending matches panel when there are expired ones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final metrics = TenantMetricsModel(
      bookings: const BookingsMetrics(total: 10),
      payments: const PaymentsMetrics(total: 5, revenue: 1200),
      users: const UsersMetrics(professors: 2, students: 12),
      courts: const CourtsMetrics(total: 3),
      topProfessors: const [],
    );
    final matches = MockMatchRepository();
    when(() => matches.getClubPendingMatches()).thenAnswer(
      (_) async => [
        ClubPendingMatch(
          id: 'm1',
          winnerName: 'Ana',
          loserName: 'Beto',
          score: '6-4',
          reportedByName: 'Ana',
          reportedAt: DateTime.utc(2026, 12, 26, 10),
          hoursWaiting: 50,
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tenantMetricsProvider.overrideWithValue(AsyncValue.data(metrics)),
          matchRepositoryProvider.overrideWithValue(matches),
        ],
        child: const MaterialApp(home: TenantAdminHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Partidos por validar'), findsOneWidget);
    expect(find.text('Ana vs Beto (6-4)'), findsOneWidget);
  });
}
