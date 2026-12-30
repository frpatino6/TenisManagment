import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';
import 'package:tennis_management/core/widgets/error_widget.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/day_summary_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_config_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/tenant_admin_repository.dart';
import 'package:tennis_management/features/matches/domain/models/club_pending_match.dart';
import 'package:tennis_management/features/matches/domain/repositories/match_repository.dart';
import 'package:tennis_management/features/matches/presentation/providers/match_providers.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_metrics_model.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_admin_home_screen.dart';

class MockMatchRepository extends Mock implements MatchRepository {}

class MockTenantAdminRepository extends Mock implements TenantAdminRepository {}

class MockAuthNotifier extends AuthNotifier {
  @override
  AsyncValue<UserModel?> build() => const AsyncValue.data(null);

  @override
  Future<void> signOut() async => throw Exception('boom');
}

MockMatchRepository emptyClubPending() {
  final matches = MockMatchRepository();
  when(
    () => matches.getClubPendingMatches(),
  ).thenAnswer((_) async => <ClubPendingMatch>[]);
  return matches;
}

void main() {
  const genericError = 'Algo salió mal. Inténtalo de nuevo.';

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

  group('redesigned home', () {
    Future<void> pumpHome(
      WidgetTester tester, {
      Size size = const Size(400, 3000),
      double textScale = 1,
      String? clubName = 'Club Norte',
      MockAuthNotifier? auth,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = MockTenantAdminRepository();
      when(() => repository.getTenantInfo()).thenAnswer((_) async {
        if (clubName == null) throw Exception('boom');
        return TenantConfigModel(
          id: 't1',
          name: clubName,
          slug: 'club',
          isActive: true,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            tenantMetricsProvider.overrideWithValue(
              const AsyncValue.data(
                TenantMetricsModel(
                  bookings: BookingsMetrics(total: 10),
                  payments: PaymentsMetrics(total: 5, revenue: 98765432),
                  users: UsersMetrics(professors: 2, students: 12),
                  courts: CourtsMetrics(total: 3),
                  topProfessors: [
                    TopProfessor(
                      professorId: 'p1',
                      professorName: 'Laura',
                      bookingsCount: 1,
                    ),
                  ],
                ),
              ),
            ),
            daySummaryProvider.overrideWith(
              (ref) async => const DaySummaryModel(
                date: '2026-12-29',
                totalBookings: 0,
                confirmedBookings: 0,
                pendingBookings: 0,
                collected: 98765432,
                receivable: 0,
                studentCredit: 0,
              ),
            ),
            tenantAdminRepositoryProvider.overrideWithValue(repository),
            matchRepositoryProvider.overrideWithValue(emptyClubPending()),
            if (auth != null) authNotifierProvider.overrideWith(() => auth),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: const TenantAdminHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    double top(WidgetTester tester, String text) =>
        tester.getTopLeft(find.text(text)).dy;

    testWidgets('orders sections and removes duplicated metrics', (
      tester,
    ) async {
      await pumpHome(tester);

      final order = [
        'Club Norte',
        'Resumen de hoy',
        'Día a día',
        'Gestión',
        'Club',
        'Totales del club',
        'Profesores Más Activos',
      ].map((text) => top(tester, text)).toList();
      expect(order, [...order]..sort());
      expect(find.text('Cobrado hoy'), findsOneWidget);
      expect(find.text('Todo al día'), findsOneWidget);
      expect(find.text('Saldo a favor de alumnos'), findsOneWidget);
      expect(find.text('Configurar Centro'), findsNothing);
      expect(find.text('Configurar centro'), findsOneWidget);
      expect(find.text('Ingresos desde el inicio'), findsOneWidget);
      expect(find.text('1 reserva en total'), findsOneWidget);
    });

    testWidgets('falls back to the panel name without club info', (
      tester,
    ) async {
      await pumpHome(tester, clubName: null);

      expect(find.text('Panel de Administración'), findsOneWidget);
    });

    testWidgets('does not clip or overflow at 320px with large text', (
      tester,
    ) async {
      await pumpHome(tester, size: const Size(320, 6000), textScale: 2);

      expect(tester.takeException(), isNull);
      expect(find.text(r'$98.765.432'), findsNWidgets(2));
      expect(
        top(tester, 'Vista Canchas'),
        greaterThan(top(tester, 'Reservas')),
      );
    });

    testWidgets('lays actions out in one row when labels fit', (tester) async {
      await pumpHome(tester, size: const Size(800, 3000));

      for (final label in ['Vista Canchas', 'Deudas', 'Facturación']) {
        expect(top(tester, label), top(tester, 'Reservas'));
      }
      expect(top(tester, 'Ranking'), greaterThan(top(tester, 'Canchas')));
      expect(top(tester, 'Torneos'), top(tester, 'Ranking'));
    });

    testWidgets('groups each section in a single panel', (tester) async {
      await pumpHome(tester);

      Finder panelOf(String text) => find.ancestor(
        of: find.text(text),
        matching: find.byType(FrostedPanel),
      );

      expect(panelOf('Reservas'), findsOneWidget);
      expect(
        tester.element(panelOf('Reservas')),
        tester.element(panelOf('Día a día')),
      );
      expect(
        tester.element(panelOf('Visible en el directorio de clubes')),
        tester.element(panelOf('Club')),
      );
    });

    testWidgets('keeps scrolled content below the status bar', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 40);
      await pumpHome(tester, size: const Size(400, 600));

      expect(tester.getTopLeft(find.byType(CustomScrollView)).dy, 40);
    });

    testWidgets('exposes headers, buttons and grouped values', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpHome(tester);

      expect(find.byTooltip('Mi cuenta'), findsOneWidget);
      for (final title in ['Club Norte', 'Resumen de hoy', 'Día a día']) {
        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(isHeader: true),
        );
      }
      expect(
        tester.getSemantics(find.text('Deudas')),
        isSemantics(label: 'Deudas', isButton: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.text('Pagos desde el inicio')),
        isSemantics(
          label: 'Pagos desde el inicio\n5',
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Canchas activas')),
        isSemantics(label: 'Canchas activas\n3'),
      );
      handle.dispose();
    });

    testWidgets('shows a plain message when logout fails', (tester) async {
      await pumpHome(tester, auth: MockAuthNotifier());

      await tester.tap(find.byTooltip('Mi cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar Sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión').last);
      await tester.pumpAndSettle();

      expect(
        find.text('No pudimos cerrar sesión. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      expect(find.textContaining('boom'), findsNothing);
    });
  });

  group('metrics state', () {
    Future<void> pumpHome(
      WidgetTester tester,
      Future<TenantMetricsModel> Function() metrics,
    ) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            tenantMetricsProvider.overrideWith((ref) => metrics()),
            matchRepositoryProvider.overrideWithValue(emptyClubPending()),
          ],
          child: const MaterialApp(home: TenantAdminHomeScreen()),
        ),
      );
      await tester.pump();
    }

    void expectHomeActions() {
      expect(find.text('Resumen de hoy'), findsOneWidget);
      expect(find.text('Reservas'), findsOneWidget);
      expect(find.byTooltip('Mi cuenta'), findsOneWidget);
    }

    testWidgets('keeps actions visible while metrics load', (tester) async {
      await pumpHome(tester, () => Completer<TenantMetricsModel>().future);

      expectHomeActions();
      expect(find.text('Cargando métricas...'), findsOneWidget);
    });

    testWidgets('limits a metrics error to the totals and retries', (
      tester,
    ) async {
      var calls = 0;
      await pumpHome(tester, () async {
        calls++;
        if (calls == 1) throw Exception('sin métricas');
        return const TenantMetricsModel(
          bookings: BookingsMetrics(total: 10),
          payments: PaymentsMetrics(total: 5, revenue: 1200),
          users: UsersMetrics(professors: 2, students: 12),
          courts: CourtsMetrics(total: 3),
          topProfessors: [],
        );
      });
      await tester.pump();

      expectHomeActions();
      expect(find.textContaining('sin métricas'), findsNothing);
      expect(find.text(genericError), findsOneWidget);
      expect(find.text('Totales del club'), findsNothing);
      expect(find.byType(RefreshIndicator), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text(genericError),
            matching: find.byType(AppErrorWidget),
          ),
          matching: find.text('Reintentar'),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Totales del club'), findsOneWidget);
    });
  });
}
