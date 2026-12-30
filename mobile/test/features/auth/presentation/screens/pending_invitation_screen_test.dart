import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/domain/services/auth_service.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/auth/presentation/screens/pending_invitation_screen.dart';

import '../../../../helpers/large_text.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  group('PendingInvitationScreen', () {
    late MockAuthService authService;

    setUp(() {
      authService = MockAuthService();
    });

    Future<ProviderContainer> pumpScreen(WidgetTester tester) async {
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          firebaseAuthProvider.overrideWith((ref) => const Stream.empty()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: PendingInvitationScreen()),
        ),
      );
      return container;
    }

    testWidgets('should show pending message and actions', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Pendiente de invitación'), findsOneWidget);
      expect(find.text('Comprobar de nuevo'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsOneWidget);
    });

    testWidgets('should refresh user when check again is tapped', (
      tester,
    ) async {
      const user = UserModel(
        id: '1',
        email: 'a@b.com',
        name: 'A',
        role: 'professor',
      );
      when(() => authService.getUserInfo()).thenAnswer((_) async => user);
      final container = await pumpScreen(tester);

      await tester.tap(find.text('Comprobar de nuevo'));
      await tester.pumpAndSettle();

      verify(() => authService.getUserInfo()).called(1);
      expect(container.read(authNotifierProvider).value, equals(user));
    });

    testWidgets('should show error when refresh fails', (tester) async {
      when(() => authService.getUserInfo()).thenThrow(Exception('sin red'));
      await pumpScreen(tester);

      await tester.tap(find.text('Comprobar de nuevo'));
      await tester.pumpAndSettle();

      expect(find.textContaining('sin red'), findsOneWidget);
    });

    testWidgets('should sign out when sign out is tapped', (tester) async {
      when(() => authService.signOut()).thenAnswer((_) async {});
      await pumpScreen(tester);

      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();

      verify(() => authService.signOut()).called(1);
    });

    for (final brightness in Brightness.values) {
      testWidgets(
        'should fit large text on a small phone in ${brightness.name}',
        (tester) async {
          useSmallPhone(tester);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authServiceProvider.overrideWithValue(authService),
                firebaseAuthProvider.overrideWith(
                  (ref) => const Stream.empty(),
                ),
              ],
              child: largeTextApp(const PendingInvitationScreen(), brightness),
            ),
          );
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Cerrar sesión'));

          expect(tester.takeException(), isNull);
          expect(find.byType(FrostedSurface), findsOneWidget);
        },
      );
    }
  });
}
