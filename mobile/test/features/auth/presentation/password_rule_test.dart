import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/auth/presentation/screens/register_screen.dart';

void main() {
  group('RegisterScreen password rule', () {
    Future<void> submitWithPassword(
      WidgetTester tester,
      String password,
    ) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: RegisterScreen())),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Juan Perez');
      await tester.enterText(fields.at(1), 'juan@example.com');
      await tester.enterText(fields.at(2), '3001234567');
      await tester.enterText(fields.at(3), password);
      await tester.enterText(fields.at(4), password);
      tester.state<FormState>(find.byType(Form)).validate();
      await tester.pumpAndSettle();
    }

    const message =
        'La contraseña debe tener al menos 8 caracteres y un número';

    testWidgets('should reject password shorter than 8 characters', (
      tester,
    ) async {
      await submitWithPassword(tester, 'abc1234');

      expect(find.text(message), findsOneWidget);
    });

    testWidgets('should reject password without a digit', (tester) async {
      await submitWithPassword(tester, 'abcdefgh');

      expect(find.text(message), findsOneWidget);
    });
  });
}
