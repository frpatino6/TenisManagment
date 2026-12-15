import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/features/auth/domain/services/auth_service.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockGoogleSignIn extends Mock implements GoogleSignIn {}

class MockHttpClient extends Mock implements http.Client {}

void main() {
  group('AuthService.sendPasswordResetEmail', () {
    late MockFirebaseAuth mockFirebaseAuth;
    late AuthService authService;

    setUp(() {
      mockFirebaseAuth = MockFirebaseAuth();
      authService = AuthService(
        firebaseAuth: mockFirebaseAuth,
        googleSignIn: MockGoogleSignIn(),
        httpClient: MockHttpClient(),
      );
    });

    test('should send the Firebase reset email to the given address', () async {
      when(
        () =>
            mockFirebaseAuth.sendPasswordResetEmail(email: any(named: 'email')),
      ).thenAnswer((_) async {});

      await authService.sendPasswordResetEmail('jugador@example.com');

      verify(
        () => mockFirebaseAuth.sendPasswordResetEmail(
          email: 'jugador@example.com',
        ),
      ).called(1);
    });

    test(
      'should throw AuthException with simple message on invalid-email',
      () async {
        when(
          () => mockFirebaseAuth.sendPasswordResetEmail(
            email: any(named: 'email'),
          ),
        ).thenThrow(
          FirebaseAuthException(code: 'invalid-email', message: 'raw'),
        );

        expect(
          () => authService.sendPasswordResetEmail('no-es-correo'),
          throwsA(
            isA<AuthException>()
                .having(
                  (e) => e.message,
                  'message',
                  'Escribe un correo electrónico válido',
                )
                .having((e) => e.code, 'code', 'invalid-email'),
          ),
        );
      },
    );

    test(
      'should throw AuthException with simple message on network error',
      () async {
        when(
          () => mockFirebaseAuth.sendPasswordResetEmail(
            email: any(named: 'email'),
          ),
        ).thenThrow(FirebaseAuthException(code: 'network-request-failed'));

        expect(
          () => authService.sendPasswordResetEmail('jugador@example.com'),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              'Revisa tu conexión a internet e inténtalo de nuevo',
            ),
          ),
        );
      },
    );

    test(
      'should throw AuthException with retry message on too-many-requests',
      () async {
        when(
          () => mockFirebaseAuth.sendPasswordResetEmail(
            email: any(named: 'email'),
          ),
        ).thenThrow(FirebaseAuthException(code: 'too-many-requests'));

        expect(
          () => authService.sendPasswordResetEmail('jugador@example.com'),
          throwsA(
            isA<AuthException>()
                .having(
                  (e) => e.message,
                  'message',
                  'Hiciste demasiados intentos. Espera unos minutos e inténtalo de nuevo',
                )
                .having((e) => e.code, 'code', 'too-many-requests'),
          ),
        );
      },
    );

    test('should complete silently when the user does not exist', () async {
      when(
        () =>
            mockFirebaseAuth.sendPasswordResetEmail(email: any(named: 'email')),
      ).thenThrow(FirebaseAuthException(code: 'user-not-found'));

      await expectLater(
        authService.sendPasswordResetEmail('desconocido@example.com'),
        completes,
      );
    });

    test(
      'should throw AuthException with generic message on non Firebase error',
      () async {
        when(
          () => mockFirebaseAuth.sendPasswordResetEmail(
            email: any(named: 'email'),
          ),
        ).thenThrow(Exception('socket closed'));

        expect(
          () => authService.sendPasswordResetEmail('jugador@example.com'),
          throwsA(
            isA<AuthException>()
                .having(
                  (e) => e.message,
                  'message',
                  'No pudimos enviar el correo. Inténtalo de nuevo más tarde',
                )
                .having((e) => e.code, 'code', 'PASSWORD_RESET_FAILED'),
          ),
        );
      },
    );

    test(
      'should throw generic AuthException on unknown Firebase error',
      () async {
        when(
          () => mockFirebaseAuth.sendPasswordResetEmail(
            email: any(named: 'email'),
          ),
        ).thenThrow(FirebaseAuthException(code: 'internal-error'));

        expect(
          () => authService.sendPasswordResetEmail('jugador@example.com'),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              'No pudimos enviar el correo. Inténtalo de nuevo más tarde',
            ),
          ),
        );
      },
    );
  });
}
