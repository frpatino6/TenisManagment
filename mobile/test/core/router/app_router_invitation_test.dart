import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:go_router/go_router.dart';
import 'package:tennis_management/features/student/presentation/providers/student_provider.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/router/app_router.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/matches/domain/repositories/match_repository.dart';
import 'package:tennis_management/features/matches/presentation/providers/match_providers.dart';
import 'package:tennis_management/features/ranking/infrastructure/repositories/mock_ranking_repository.dart';
import 'package:tennis_management/features/ranking/presentation/providers/ranking_providers.dart';

class FakeAuthNotifier extends AuthNotifier {
  final UserModel? user;

  FakeAuthNotifier(this.user);

  @override
  AsyncValue<UserModel?> build() => AsyncValue.data(user);

  @override
  Future<void> signOut() async {}
}

class FakeTenantNotifier extends TenantNotifier {
  @override
  AsyncValue<String?> build() => const AsyncValue.data('tenant-1');
}

class MockMatchRepository extends Mock implements MatchRepository {}

MockMatchRepository emptyMatches() {
  final matches = MockMatchRepository();
  when(() => matches.getPendingMatches()).thenAnswer((_) async => []);
  return matches;
}

void main() {
  group('appRouter redirect', () {
    const pendingProfessor = UserModel(
      id: '1',
      email: 'p@b.com',
      name: 'P',
      role: 'professor',
      pendingInvitation: true,
    );

    Future<GoRouter> pumpRouter(
      WidgetTester tester, {
      UserModel? user,
      bool roleRequired = false,
    }) async {
      final container = ProviderContainer(
        overrides: [
          authNotifierProvider.overrideWith(() => FakeAuthNotifier(user)),
          authStateProvider.overrideWith((ref) => Stream.value(user)),
          tenantNotifierProvider.overrideWith(() => FakeTenantNotifier()),
          hasTenantProvider.overrideWithValue(true),
          rankingRepositoryProvider.overrideWithValue(MockRankingRepository()),
          matchRepositoryProvider.overrideWithValue(emptyMatches()),
          studentBookingsProvider.overrideWith((ref) async => []),
        ],
      );
      addTearDown(container.dispose);
      if (roleRequired) {
        container.read(roleRequiredProvider.notifier).setRequired(true);
      }
      final router = container.read(appRouterProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    String location(GoRouter router) =>
        router.routerDelegate.currentConfiguration.uri.path;

    testWidgets('should redirect pending professor to pending invitation', (
      tester,
    ) async {
      final router = await pumpRouter(tester, user: pendingProfessor);

      expect(location(router), equals('/pending-invitation'));
      expect(find.text('Pendiente de invitación'), findsOneWidget);
    });

    testWidgets('should keep pending professor out of other routes', (
      tester,
    ) async {
      final router = await pumpRouter(tester, user: pendingProfessor);

      router.go('/professor-home');
      await tester.pumpAndSettle();

      expect(location(router), equals('/pending-invitation'));
    });

    testWidgets(
      'should send unauthenticated user from pending invitation to login',
      (tester) async {
        final router = await pumpRouter(tester);

        router.go('/pending-invitation');
        await tester.pumpAndSettle();

        expect(location(router), equals('/login'));
      },
    );

    for (final role in ['student', 'tenant_admin']) {
      testWidgets('should let $role open the ranking', (tester) async {
        final router = await pumpRouter(
          tester,
          user: UserModel(id: '2', email: 'u@b.com', name: 'U', role: role),
        );

        router.go('/ranking');
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(location(router), equals('/ranking'));
      });
    }

    testWidgets('should redirect to choose role when role is required', (
      tester,
    ) async {
      final router = await pumpRouter(tester, roleRequired: true);

      expect(location(router), equals('/choose-role'));
      expect(find.text('Soy estudiante'), findsOneWidget);
    });
  });
}
