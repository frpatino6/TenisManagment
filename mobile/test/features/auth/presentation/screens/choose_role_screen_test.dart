import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/domain/services/auth_service.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/auth/presentation/screens/choose_role_screen.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  group('ChooseRoleScreen', () {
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
          child: const MaterialApp(home: ChooseRoleScreen()),
        ),
      );
      return container;
    }

    testWidgets('should show both role options and cancel', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Soy estudiante'), findsOneWidget);
      expect(find.text('Soy profesor'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
    });

    testWidgets('should complete selection with student role', (tester) async {
      const user = UserModel(
        id: '1',
        email: 'a@b.com',
        name: 'A',
        role: 'student',
      );
      when(
        () => authService.completeRoleSelection('student'),
      ).thenAnswer((_) async => user);
      final container = await pumpScreen(tester);
      container.read(roleRequiredProvider.notifier).setRequired(true);

      await tester.tap(find.text('Soy estudiante'));
      await tester.pumpAndSettle();

      verify(() => authService.completeRoleSelection('student')).called(1);
      expect(container.read(roleRequiredProvider), isFalse);
    });

    testWidgets('should complete selection with professor role', (
      tester,
    ) async {
      const user = UserModel(
        id: '1',
        email: 'a@b.com',
        name: 'A',
        role: 'professor',
      );
      when(
        () => authService.completeRoleSelection('professor'),
      ).thenAnswer((_) async => user);
      await pumpScreen(tester);

      await tester.tap(find.text('Soy profesor'));
      await tester.pumpAndSettle();

      verify(() => authService.completeRoleSelection('professor')).called(1);
    });

    testWidgets('should show error when selection fails', (tester) async {
      when(
        () => authService.completeRoleSelection(any()),
      ).thenThrow(Exception('fallo'));
      await pumpScreen(tester);

      await tester.tap(find.text('Soy profesor'));
      await tester.pumpAndSettle();

      expect(find.textContaining('fallo'), findsOneWidget);
    });

    testWidgets('should clear role required and sign out on cancel', (
      tester,
    ) async {
      when(() => authService.signOut()).thenAnswer((_) async {});
      final container = await pumpScreen(tester);
      container.read(roleRequiredProvider.notifier).setRequired(true);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(container.read(roleRequiredProvider), isFalse);
      verify(() => authService.signOut()).called(1);
    });
  });
}
