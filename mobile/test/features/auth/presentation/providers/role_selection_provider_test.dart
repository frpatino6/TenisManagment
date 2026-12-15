import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/exceptions/auth_exception.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/domain/services/auth_service.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  group('role selection flow', () {
    late MockAuthService authService;
    late ProviderContainer container;

    const user = UserModel(
      id: '1',
      email: 'a@b.com',
      name: 'A',
      role: 'student',
    );

    setUp(() {
      authService = MockAuthService();
      container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(authService)],
      );
      addTearDown(container.dispose);
    });

    test('should start with role not required', () {
      expect(container.read(roleRequiredProvider), isFalse);
    });

    test(
      'should set role required when google sign in returns ROLE_REQUIRED',
      () async {
        when(() => authService.signInWithGoogle()).thenThrow(
          const AuthException(
            'Elige tu rol',
            code: AuthService.roleRequiredCode,
          ),
        );

        await container.read(authNotifierProvider.notifier).signInWithGoogle();

        expect(container.read(roleRequiredProvider), isTrue);
        expect(container.read(authErrorProvider), isNull);
        expect(container.read(authLoadingProvider), isFalse);
      },
    );

    test(
      'should set error and rethrow when google sign in fails otherwise',
      () async {
        when(
          () => authService.signInWithGoogle(),
        ).thenThrow(const AuthException('boom', code: 'OTHER'));

        await expectLater(
          container.read(authNotifierProvider.notifier).signInWithGoogle(),
          throwsA(isA<AuthException>()),
        );

        expect(container.read(roleRequiredProvider), isFalse);
        expect(container.read(authErrorProvider), isNotNull);
      },
    );

    test(
      'should set user and clear role required when completeRoleSelection succeeds',
      () async {
        when(
          () => authService.completeRoleSelection('student'),
        ).thenAnswer((_) async => user);
        container.read(roleRequiredProvider.notifier).setRequired(true);

        await container
            .read(authNotifierProvider.notifier)
            .completeRoleSelection('student');

        expect(container.read(authNotifierProvider).value, equals(user));
        expect(container.read(roleRequiredProvider), isFalse);
        expect(container.read(authLoadingProvider), isFalse);
      },
    );

    test(
      'should keep role required and set error when completeRoleSelection fails',
      () async {
        when(
          () => authService.completeRoleSelection(any()),
        ).thenThrow(Exception('fallo'));
        container.read(roleRequiredProvider.notifier).setRequired(true);

        await expectLater(
          container
              .read(authNotifierProvider.notifier)
              .completeRoleSelection('professor'),
          throwsException,
        );

        expect(container.read(roleRequiredProvider), isTrue);
        expect(container.read(authErrorProvider), contains('fallo'));
      },
    );

    test(
      'should clear role required and sign out when cancelRoleSelection',
      () async {
        when(() => authService.signOut()).thenAnswer((_) async {});
        container.read(roleRequiredProvider.notifier).setRequired(true);

        await container
            .read(authNotifierProvider.notifier)
            .cancelRoleSelection();

        expect(container.read(roleRequiredProvider), isFalse);
        verify(() => authService.signOut()).called(1);
      },
    );
  });
}
