import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/auth/domain/services/auth_service.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/auth/presentation/screens/login_screen.dart';

void main() {
  group('LoginScreen', () {
    testWidgets('should display login form elements', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp(home: LoginScreen())),
      );

      // Wait for initial build
      await tester.pumpAndSettle();

      // Verify header elements
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(find.text('Inicia sesión en tu cuenta'), findsOneWidget);

      // Verify form fields
      expect(
        find.byType(TextFormField),
        findsAtLeastNWidgets(2),
      ); // Email and password
    });

    testWidgets('should display email and password fields', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp(home: LoginScreen())),
      );

      await tester.pumpAndSettle();

      // Find text fields
      final textFields = find.byType(TextFormField);
      expect(textFields, findsAtLeastNWidgets(2));
    });

    testWidgets('should display login button', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp(home: LoginScreen())),
      );

      await tester.pumpAndSettle();

      // The login button should be present
      // It might be a CustomButton or ElevatedButton
      expect(find.text('Iniciar Sesión'), findsOneWidget);
    });

    testWidgets('should display Google sign in button', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp(home: LoginScreen())),
      );

      await tester.pumpAndSettle();

      // Google button should be present
      expect(find.text('Continuar con Google'), findsOneWidget);
    });

    testWidgets('should display forgot password action', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp(home: LoginScreen())),
      );

      await tester.pumpAndSettle();

      expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    });

    testWidgets('should display register link', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp(home: LoginScreen())),
      );

      await tester.pumpAndSettle();

      // Register link should be present
      expect(find.text('Regístrate'), findsOneWidget);
    });

    testWidgets('should name the password toggle and switch it', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byTooltip('Mostrar contraseña'));
      await tester.tap(find.byTooltip('Mostrar contraseña'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Ocultar contraseña'), findsOneWidget);
    });

    testWidgets('should announce the label of each field once', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      for (final (index, label) in ['Email', 'Contraseña'].indexed) {
        final node = tester.getSemantics(find.byType(EditableText).at(index));
        expect(node.flagsCollection.isTextField, isTrue);
        expect(RegExp('^$label', multiLine: true).allMatches(node.label), [
          anything,
        ]);
        expect(find.bySemanticsLabel(label), findsNothing);
      }
      handle.dispose();
    });

    testWidgets('should focus the first invalid field', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();
      bool focused(int index) => tester
          .widget<EditableText>(find.byType(EditableText).at(index))
          .focusNode
          .hasFocus;

      await tester.ensureVisible(find.text('Iniciar Sesión'));
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();
      expect(focused(0), isTrue);

      await tester.enterText(
        find.byType(TextFormField).first,
        'jugador@example.com',
      );
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();
      expect(focused(1), isTrue);
    });

    testWidgets('should keep the login button above the keyboard', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411, 890);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextFormField).last);
      tester.view.viewInsets = const FakeViewPadding(bottom: 400);
      await tester.pumpAndSettle();

      final button = tester.getRect(find.byType(ElevatedButton));
      expect(button.bottom, lessThanOrEqualTo(890 - 400));
    });

    testWidgets('should announce a login error above the button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      tester.view.physicalSize = const Size(411, 890);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(retry: (_, _) => null);
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      container.read(authErrorProvider.notifier).setError('Datos incorrectos');
      await tester.pumpAndSettle();

      final error = tester.getRect(find.text('Datos incorrectos'));
      expect(error.top, greaterThanOrEqualTo(0));
      expect(
        error.bottom,
        lessThan(tester.getRect(find.byType(ElevatedButton)).top),
      );
      expect(
        tester
            .getSemantics(find.text('Datos incorrectos'))
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      expect(find.byTooltip('Cerrar'), findsOneWidget);
      handle.dispose();
    });

    for (final brightness in Brightness.values) {
      testWidgets(
        'should meet accessibility guidelines in ${brightness.name}',
        (tester) async {
          final handle = tester.ensureSemantics();
          tester.view.physicalSize = const Size(411, 890);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: ThemeData(brightness: brightness),
                home: const LoginScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        },
      );
    }

    testWidgets('should show loading screen when auth state is loading', (
      WidgetTester tester,
    ) async {
      // This test verifies that the screen handles loading state
      // The actual loading state is managed by authStateProvider which is a StreamProvider
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp(home: LoginScreen())),
      );

      // Initially, the screen might show loading
      await tester.pump();

      // After settling, the login form should be visible
      await tester.pumpAndSettle();

      // Verify that the form is displayed (not stuck in loading)
      expect(find.text('Bienvenido'), findsOneWidget);
    });

    testWidgets('should ask for an email when password recovery has none', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('¿Olvidaste tu contraseña?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('¿Olvidaste tu contraseña?'));
      await tester.pump();

      expect(
        find.text(
          'Escribe tu correo arriba para enviarte el enlace de recuperación',
        ),
        findsOneWidget,
      );
    });

    testWidgets('should confirm the reset email and ignore a second tap', (
      WidgetTester tester,
    ) async {
      final firebaseAuth = _MockFirebaseAuth();
      final completer = Completer<void>();
      when(
        () => firebaseAuth.sendPasswordResetEmail(email: any(named: 'email')),
      ).thenAnswer((_) => completer.future);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(
              AuthService(
                firebaseAuth: firebaseAuth,
                googleSignIn: _MockGoogleSignIn(),
                httpClient: _MockHttpClient(),
              ),
            ),
          ],
          child: MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Tu email'),
        'jugador@example.com',
      );
      await tester.ensureVisible(find.text('¿Olvidaste tu contraseña?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('¿Olvidaste tu contraseña?'));
      await tester.pump();
      await tester.tap(find.text('¿Olvidaste tu contraseña?'));
      await tester.pump();

      verify(
        () => firebaseAuth.sendPasswordResetEmail(email: 'jugador@example.com'),
      ).called(1);

      completer.complete();
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Te enviamos un correo para restablecer tu contraseña. Revisa tu bandeja de entrada',
        ),
        findsOneWidget,
      );
    });

    for (final brightness in Brightness.values) {
      testWidgets(
        'should use the student glass at 411 px in ${brightness.name}',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(411, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: ThemeData(brightness: brightness),
                home: const LoginScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final scaffold = tester.widget<FrostedScaffold>(
            find.byType(FrostedScaffold),
          );
          expect(scaffold.palette, FrostedPalette.student);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('should not offer to remember the password', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Checkbox), findsNothing);
      expect(find.text('Recordar contraseña'), findsNothing);
    });

    testWidgets('should configure keyboard actions and autofill', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();

      expect(fields.first.textInputAction, TextInputAction.next);
      expect(fields.first.autofillHints, [
        AutofillHints.email,
        AutofillHints.username,
      ]);
      expect(fields.last.textInputAction, TextInputAction.done);
      expect(fields.last.autofillHints, [AutofillHints.password]);
      expect(find.byType(AutofillGroup), findsOneWidget);
    });

    for (final isLoading in [false, true]) {
      testWidgets('should handle keyboard submit with loading $isLoading', (
        tester,
      ) async {
        final firebaseAuth = _MockFirebaseAuth();
        when(
          () => firebaseAuth.signInWithEmailAndPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenThrow(FirebaseAuthException(code: 'wrong-password'));
        final container = ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            authServiceProvider.overrideWithValue(
              AuthService(
                firebaseAuth: firebaseAuth,
                googleSignIn: _MockGoogleSignIn(),
                httpClient: _MockHttpClient(),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: LoginScreen()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField).first,
          'jugador@example.com',
        );
        await tester.enterText(find.byType(TextFormField).last, 'secreto1');
        container.read(authLoadingProvider.notifier).setLoading(isLoading);
        await tester.pump();

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        Future<UserCredential> signIn() =>
            firebaseAuth.signInWithEmailAndPassword(
              email: 'jugador@example.com',
              password: 'secreto1',
            );
        if (isLoading) {
          verifyNever(signIn);
        } else {
          verify(signIn).called(1);
        }
      });
    }

    testWidgets('should fit the Google button without scrolling at 411x890', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411, 890);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 48, bottom: 48);
      tester.view.viewPadding = const FakeViewPadding(top: 48, bottom: 48);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      final button = tester.getRect(find.text('Continuar con Google'));
      expect(button.top, greaterThanOrEqualTo(48));
      expect(button.bottom + 16, lessThanOrEqualTo(890 - 48));
    });

    testWidgets('should skip the entrance when animations are disabled', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Animate), findsNothing);
    });

    testWidgets('should not overflow with text at twice the size', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411, 890);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('should not overflow with the keyboard open', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(411, 800);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 350);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('should show whole button labels with text scale 2.0', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );
      await tester.pumpAndSettle();

      for (final label in ['Iniciar Sesión', 'Continuar con Google']) {
        final text = find.text(label);
        final button = find.ancestor(
          of: text,
          matching: find.bySubtype<ButtonStyleButton>(),
        );
        final paragraph = tester.renderObject<RenderParagraph>(text);

        expect(
          paragraph.size.height,
          greaterThanOrEqualTo(
            paragraph.getMaxIntrinsicHeight(paragraph.size.width),
          ),
          reason: label,
        );
        expect(
          tester.getRect(button).intersect(tester.getRect(text)),
          tester.getRect(text),
          reason: label,
        );
      }
      expect(tester.takeException(), isNull);
    });
  });
}

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockGoogleSignIn extends Mock implements GoogleSignIn {}

class _MockHttpClient extends Mock implements http.Client {}
